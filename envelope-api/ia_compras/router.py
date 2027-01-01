from fastapi import APIRouter, Depends, HTTPException, BackgroundTasks
from ia_compras.models_compras import (
    IngestaoRequest, IngestaoExtraidaRequest, CompraExtraida, FeedbackItemRequest,
    ConfirmarCompraRequest, MergeProdutoRequest, ListaComprasGerada, ItemExtraido,
    AtualizarPerfilRequest, NotificacaoIfoodRequest,
)
from ia_compras.agente_extrator import processar_nota
from ia_compras.forma_pagamento import forma_do_cupom, forma_pagamento_da_compra
from ia_compras.mongo_client import get_compras_collection, get_dicionario_collection, get_perfis_collection
from auth import AuthUser, get_current_user, assert_mesma_familia, assert_mesmo_usuario
from datetime import datetime
from database import get_supabase
from receita_pix import lancar_pix_recebido
from ia_compras.pendentes_resolvidas import tirar_resolvidas
from ia_compras.dedup_notificacao import (
    achar_duplicata, ficar_com_a_mais_antiga, para_iso, registrar_origem, registrar_repeticao,
)
import logging

from cartao_familia import cartao_da_familia
from parcelas_cartao import compromisso_da_parcelada, gravar_parcelas_ou_desfazer
router = APIRouter()
logger = logging.getLogger(__name__)


@router.get("/scrape")
def scrape_nfce(
    qr_code_url: str,
    user: AuthUser = Depends(get_current_user),
):
    """Faz o scraping da NFC-e no servidor e retorna o HTML/XML bruto.

    O celular chama este endpoint, recebe o HTML, processa com Gemini localmente
    (IP residencial do usuário, sem bloqueio geo) e envia o resultado para
    /salvar_extraido. Separação de responsabilidades:
      - Render: scraping (não bloqueado pela SEFAZ)
      - Celular: Gemini (não bloqueado pelo Google)
    """
    from ia_compras.scraper_sefaz import raspar_nfce, extrair_texto_nota, SefazIndisponivelError
    from ia_compras.models_compras import validar_url_nfce
    try:
        qr_code_url = validar_url_nfce(qr_code_url)
    except ValueError as e:
        raise HTTPException(422, str(e))
    try:
        html = raspar_nfce(qr_code_url)
        texto_limpo = extrair_texto_nota(html)
        return {"texto_limpo": texto_limpo, "comprimento": len(texto_limpo)}
    except SefazIndisponivelError as e:
        raise HTTPException(503, str(e))
    except Exception as e:
        raise HTTPException(422, f"Erro ao acessar SEFAZ: {e}")


@router.post("/ingestao", status_code=202)
async def ingestao_nota(
    payload: IngestaoRequest,
    bg: BackgroundTasks,
    user: AuthUser = Depends(get_current_user),
):
    fam = assert_mesma_familia(user, payload.familia_id)
    bg.add_task(
        _processar_background,
        payload.qr_code_url,
        fam,
        payload.html_payload,
    )
    return {"compra_id": "pending", "status": "processando"}


def _processar_background(qr_url: str, familia_id: str, html_payload: str | None = None):
    import asyncio
    try:
        # Em contexto de BackgroundTasks do FastAPI, pode ou não haver
        # um event loop ativo. Tentamos ambas as abordagens.
        try:
            loop = asyncio.get_running_loop()
        except RuntimeError:
            loop = None

        if loop and loop.is_running():
            # Já há um loop ativo — criar um novo loop em thread separada
            import concurrent.futures
            with concurrent.futures.ThreadPoolExecutor() as pool:
                pool.submit(
                    asyncio.run, processar_nota(qr_url, familia_id, html_payload)
                ).result()
        else:
            asyncio.run(processar_nota(qr_url, familia_id, html_payload))
        logger.info(f"Nota processada com sucesso: familia={familia_id}")
    except Exception as e:
        logger.error(f"Erro ao processar nota: {e}", exc_info=True)
        # registra a falha no Mongo para que o usuário veja em /falhas
        try:
            from uuid import uuid4
            from datetime import datetime
            from ia_compras.scraper_sefaz import SefazIndisponivelError
            # categoria pra UI mostrar dica útil
            err_str = str(e)
            if isinstance(e, SefazIndisponivelError):
                categoria = "sefaz"
            elif "GEMINI_API_KEY" in err_str or "Gemini" in err_str or "429" in err_str:
                categoria = "ia"
            else:
                categoria = "outro"
            get_compras_collection().insert_one({
                "compra_id": str(uuid4()),
                "familia_id": familia_id,
                "qr_code_url": qr_url,
                "status_integracao": "falhou",
                "erro": err_str[:300],
                "erro_categoria": categoria,
                "created_at": datetime.now().isoformat(),
                "itens": [],
            })
        except Exception as inner:
            logger.error(f"Falha ao registrar erro no Mongo: {inner}")


@router.post("/salvar_extraido", status_code=201)
def salvar_extraido(
    payload: IngestaoExtraidaRequest,
    user: AuthUser = Depends(get_current_user),
):
    """Recebe JSON já extraído pelo Gemini no mobile e salva no MongoDB.

    Usado quando o app chama o Gemini diretamente (IP residencial do usuário
    — sem bloqueio geo do Google) e envia o resultado estruturado para o backend
    apenas gravar.
    """
    from ia_compras.agente_extrator import _resolver_produto, _parse_data
    from ia_compras.models_compras import CategoriaItem
    from ia_compras.shelf_life import calcular_data_feedback
    from uuid import uuid4

    fam = assert_mesma_familia(user, payload.familia_id)
    data_compra = _parse_data(payload.data_compra) or datetime.now()

    itens_validados = []
    for item in payload.itens:
        try:
            cat = CategoriaItem(item.categoria)
        except ValueError:
            cat = CategoriaItem.OUTROS

        produto_ref_id = _resolver_produto(item.nome_padronizado, cat, fam, item.valor_unitario)
        data_fb = calcular_data_feedback(data_compra, cat)

        itens_validados.append({
            "nome_original": item.nome_original or item.nome_padronizado,
            "nome_padronizado": item.nome_padronizado,
            "produto_ref_id": produto_ref_id,
            "categoria": cat.value,
            "quantidade": item.quantidade,
            "unidade": item.unidade,
            "valor_unitario": item.valor_unitario,
            "valor_total_item": item.valor_total_item,
            "status_consumo": "ativo",
            "data_feedback_estimada": data_fb.isoformat(),
        })

    if not itens_validados or payload.valor_total <= 0:
        raise HTTPException(422, "JSON extraído inválido: sem itens ou valor_total zerado")

    col = get_compras_collection()

    # Enriquecer compra pendente existente (ex.: notificação Nubank/iFood sem
    # itens) — vincula os itens do cupom à compra já criada, sem duplicar.
    if payload.compra_id:
        alvo = col.find_one({"compra_id": payload.compra_id, "familia_id": fam})
        if alvo:
            col.update_one(
                {"compra_id": payload.compra_id, "familia_id": fam},
                {"$set": {
                    "itens": itens_validados,
                    "qr_code_url": payload.qr_code_url,
                    "valor_total": payload.valor_total,
                    "supermercado": payload.supermercado or alvo.get("supermercado") or "Desconhecido",
                    "llm_provider": "gemini_mobile",
                    "enriquecido_com_cupom": True,
                    "forma_pagamento": forma_do_cupom(payload.forma_pagamento),
                }},
            )
            logger.info(
                "salvar_extraido: compra_id=%s ENRIQUECIDA familia=%s itens=%d",
                payload.compra_id, fam, len(itens_validados),
            )
            return {"compra_id": payload.compra_id, "status": "enriquecida"}
        # Não encontrada: cai no fluxo padrão (cria nova).

    compra_id = str(uuid4())
    doc = {
        "compra_id": compra_id,
        "familia_id": fam,
        "data_compra": data_compra.isoformat(),
        "supermercado": payload.supermercado or "Desconhecido",
        "valor_total": payload.valor_total,
        "qr_code_url": payload.qr_code_url,
        "status_integracao": "pendente",
        "transacao_supabase_id": None,
        "itens": itens_validados,
        "created_at": datetime.now().isoformat(),
        "llm_provider": "gemini_mobile",
        "forma_pagamento": forma_do_cupom(payload.forma_pagamento),
    }
    col.insert_one(doc)
    logger.info("salvar_extraido: compra_id=%s familia=%s itens=%d", compra_id, fam, len(itens_validados))
    return {"compra_id": compra_id, "status": "pendente"}


@router.get("/pendentes", response_model=list[CompraExtraida])
def listar_pendentes(
    user: AuthUser = Depends(get_current_user),
    familia_id: str = None,
):
    familia_id = assert_mesma_familia(user, familia_id)
    try:
        col = get_compras_collection()
        docs = list(col.find({"familia_id": familia_id, "status_integracao": "pendente"}))
        return [_doc_to_compra(d) for d in tirar_resolvidas(get_supabase(), col, familia_id, docs)]
    except Exception as e:
        logger.warning(f"MongoDB indisponivel em /pendentes: {e}")
        return []


@router.get("/falhas")
def listar_falhas(
    user: AuthUser = Depends(get_current_user),
    familia_id: str = None,
):
    familia_id = assert_mesma_familia(user, familia_id)
    try:
        col = get_compras_collection()
        docs = list(col.find(
            {"familia_id": familia_id, "status_integracao": "falhou"},
            {"compra_id": 1, "qr_code_url": 1, "erro": 1, "created_at": 1, "_id": 0,
             "erro_categoria": 1},
        ))
        return docs
    except Exception as e:
        logger.warning(f"MongoDB indisponivel em /falhas: {e}")
        return []


@router.delete("/falhas")
def dispensar_falhas(
    user: AuthUser = Depends(get_current_user),
    familia_id: str = None,
):
    """Remove todas as falhas da família — usado pelo botão Dispensar na UI
    quando o usuário viu o erro e quer limpar o banner."""
    familia_id = assert_mesma_familia(user, familia_id)
    try:
        result = get_compras_collection().delete_many(
            {"familia_id": familia_id, "status_integracao": "falhou"}
        )
        return {"removidas": result.deleted_count}
    except Exception as e:
        logger.warning(f"MongoDB indisponivel em DELETE /falhas: {e}")
        raise HTTPException(503, "MongoDB indisponivel")


@router.post("/confirmar")
def confirmar_compra(
    payload: ConfirmarCompraRequest,
    user: AuthUser = Depends(get_current_user),
):
    fam = assert_mesma_familia(user, payload.familia_id)
    usr = assert_mesmo_usuario(user, payload.usuario_id)
    col = get_compras_collection()
    compra = col.find_one({"compra_id": payload.compra_id, "familia_id": fam})
    if not compra:
        raise HTTPException(404, "Compra nao encontrada")
    if compra["status_integracao"] != "pendente":
        raise HTTPException(400, f"Compra ja esta com status {compra['status_integracao']}")

    return integrar_compra(compra, str(payload.envelope_id), usr, fam, parcelas=payload.parcelas,
                           forma=payload.forma_pagamento, cartao_id=payload.cartao_id,
                           mes_parcela2=payload.mes_fatura_parcela2)


def integrar_compra(compra: dict, envelope_id: str, usr: str, fam: str, parcelas: int = 1,
                    forma: str | None = None, cartao_id=None, mes_parcela2: str | None = None) -> dict:
    """Lança a compra pendente como despesa no Supabase e marca como confirmada.
    Usado por /confirmar e pelo fechamento do dia (/dia/fechar). [forma] é a
    escolha da pessoa na tela e vale mais que a origem da captura. [cartao_id]
    só entra em compra no crédito."""
    forma = forma or forma_pagamento_da_compra(compra)
    col = get_compras_collection()
    db = get_supabase()
    compra_id = compra["compra_id"]

    # ── Idempotência (evita cobrança dupla) ──────────────────────────────────
    # Cenário de risco: numa confirmação anterior o INSERT no Supabase
    # funcionou mas o update do Mongo falhou (rede). A compra ficou "pendente"
    # e o usuário confirma de novo → 2ª transação = cobrança dupla.
    #
    # Defesa: o compra_id é gravado na coluna `origem_ref` da transação. Antes
    # de inserir, procuramos uma transação já existente com esse compra_id.
    # Se achar, reaproveitamos (não cobra de novo).
    existente = db.table("transacoes").select("id, envelope_id") \
        .eq("familia_id", fam).eq("origem_ref", compra_id) \
        .is_("deleted_at", "null").execute()
    if existente.data:
        transacao_id = existente.data[0]["id"]
        col.update_one(
            {"compra_id": compra_id},
            {"$set": {"status_integracao": "confirmado",
                      "transacao_supabase_id": transacao_id}},
        )
        env = db.table("envelopes").select("saldo_atual") \
            .eq("id", existente.data[0]["envelope_id"]).eq("familia_id", fam).execute()
        saldo = env.data[0]["saldo_atual"] if env.data else 0.0
        return {"transacao_id": transacao_id, "saldo_restante": saldo,
                "idempotente": True}

    fonte = compra.get("fonte", "nfce")
    num_itens = len(compra.get("itens", []))
    if fonte == "ifood":
        descricao = f"{compra['supermercado']} (iFood Benefícios)"
    elif num_itens:
        descricao = f"{compra['supermercado']} — {num_itens} itens"
    else:
        descricao = compra["supermercado"]  # captura Nubank: sem itens

    parcelado = parcelas > 1 and forma == "credito"
    valor_mes = round(float(compra["valor_total"]) / parcelas, 2) if parcelado else compra["valor_total"]
    if parcelado:
        descricao = f"{descricao} · 1/{parcelas}"

    transacao = {
        "valor": valor_mes,
        "tipo": "despesa",
        "usuario_id": usr,
        "envelope_id": envelope_id,
        "descricao": descricao,
        "data": compra["data_compra"][:10],
        "familia_id": fam,
        "origem_ref": compra_id,  # chave de idempotência
        "forma_pagamento": forma,
    }
    if cartao_id and forma == "credito":
        transacao["cartao_id"] = cartao_da_familia(db, cartao_id, fam)
    try:
        result = db.table("transacoes").insert(transacao).execute()
    except Exception as exc:
        # Se o índice único uniq_transacao_origem_ref bloquear (corrida entre
        # duas confirmações simultâneas), reaproveita a transação já criada.
        if "uniq_transacao_origem_ref" in str(exc) or "duplicate" in str(exc).lower():
            dup = db.table("transacoes").select("id") \
                .eq("familia_id", fam).eq("origem_ref", compra_id) \
                .is_("deleted_at", "null").execute()
            if dup.data:
                transacao_id = dup.data[0]["id"]
                col.update_one(
                    {"compra_id": compra_id},
                    {"$set": {"status_integracao": "confirmado",
                              "transacao_supabase_id": transacao_id}},
                )
                return {"transacao_id": transacao_id, "saldo_restante": 0.0,
                        "idempotente": True}
        raise HTTPException(500, f"Falha ao registrar transacao: {exc}")

    if not result.data:
        raise HTTPException(500, "Falha ao registrar transacao no Supabase")

    transacao_id = result.data[0]["id"]
    if parcelado:
        gravar_parcelas_ou_desfazer(db, transacao_id, compromisso_da_parcelada(
            fam, compra["supermercado"], valor_mes, parcelas, compra["data_compra"][:7], mes_parcela2))
    col.update_one(
        {"compra_id": compra_id},
        {"$set": {"status_integracao": "confirmado", "transacao_supabase_id": transacao_id,
                  "parcelas": parcelas}}
    )

    envelope = db.table("envelopes").select("saldo_atual") \
        .eq("id", envelope_id).eq("familia_id", fam).execute()
    saldo = envelope.data[0]["saldo_atual"] if envelope.data else 0.0
    return {"transacao_id": transacao_id, "saldo_restante": saldo}


@router.delete("/{compra_id}")
def cancelar_compra(
    compra_id: str,
    user: AuthUser = Depends(get_current_user),
    familia_id: str = None,
):
    familia_id = assert_mesma_familia(user, familia_id)
    col = get_compras_collection()
    result = col.update_one(
        {"compra_id": compra_id, "familia_id": familia_id},
        {"$set": {"status_integracao": "cancelado"}}
    )
    if result.matched_count == 0:
        raise HTTPException(404, "Compra nao encontrada")
    return {"status": "cancelado"}


@router.patch("/feedback")
def registrar_feedback(
    payload: FeedbackItemRequest,
    user: AuthUser = Depends(get_current_user),
):
    col = get_compras_collection()
    # Garante que a compra é da família do usuário (não permite feedback cross-tenant)
    compra = col.find_one({"compra_id": payload.compra_id, "familia_id": user.familia_id})
    if not compra:
        raise HTTPException(404, "Compra nao encontrada para esta familia")
    if payload.status.value == "em_consumo":
        from datetime import timedelta
        nova_data = (datetime.now() + timedelta(days=7)).isoformat()
        result = col.update_one(
            {"compra_id": payload.compra_id, "itens.nome_padronizado": payload.nome_padronizado},
            {"$set": {
                "itens.$.status_consumo": "ativo",
                "itens.$.data_feedback_estimada": nova_data,
            }}
        )
    else:
        result = col.update_one(
            {"compra_id": payload.compra_id, "itens.nome_padronizado": payload.nome_padronizado},
            {"$set": {"itens.$.status_consumo": payload.status.value}}
        )
    if result.matched_count == 0:
        raise HTTPException(404, "Item nao encontrado")
    return {"status": payload.status.value}


@router.get("/feedback-pendente")
def feedback_pendente(
    user: AuthUser = Depends(get_current_user),
    familia_id: str = None,
):
    familia_id = assert_mesma_familia(user, familia_id)
    try:
        col = get_compras_collection()
        now = datetime.now().isoformat()
        docs = list(col.find({
            "familia_id": familia_id,
            "status_integracao": "confirmado",
            "itens": {"$elemMatch": {
                "data_feedback_estimada": {"$lte": now},
                "status_consumo": "ativo"
            }}
        }))
        pendentes = []
        for doc in docs:
            for item in doc["itens"]:
                if item["data_feedback_estimada"] <= now and item["status_consumo"] == "ativo":
                    pendentes.append({
                        "compra_id": doc["compra_id"],
                        "nome_padronizado": item["nome_padronizado"],
                        "categoria": item["categoria"],
                        "data_compra": doc["data_compra"][:10],
                        "data_feedback_estimada": item["data_feedback_estimada"][:10],
                    })
        return pendentes
    except Exception as e:
        logger.warning(f"MongoDB indisponivel em /feedback-pendente: {e}")
        return []


@router.get("/planejar", response_model=ListaComprasGerada)
def planejar_compras(
    user: AuthUser = Depends(get_current_user),
    familia_id: str = None, dias: int = 15,
):
    familia_id = assert_mesma_familia(user, familia_id)
    from ia_compras.agente_estoque import analisar_estoque
    from ia_compras.agente_orcamento import consultar_saldo_envelope
    from ia_compras.agente_orquestrador import gerar_lista_inteligente

    estoque = analisar_estoque(familia_id)
    saldo = consultar_saldo_envelope(familia_id)
    perfil = get_perfis_collection().find_one({"familia_id": familia_id}) or {}

    # Injeta contexto nutricional para que o agente priorize proteínas/IG (Sprint 6)
    try:
        from ia_saude.mongo_client_saude import get_perfil_metabolico_col
        perfis_saude = list(get_perfil_metabolico_col().find({"familia_id": familia_id}))
        objetivos = [p.get("metabolico", {}).get("objetivo", "") for p in perfis_saude]
        if objetivos:
            perfil["_contexto_nutricional"] = {
                "objetivos_membros": objetivos,
                "priorizar_proteinas": "ganho_massa" in objetivos,
                "priorizar_baixo_ig": "perda_peso" in objetivos,
            }
    except Exception:
        pass  # módulo saúde pode não estar disponível

    return gerar_lista_inteligente(familia_id, dias, saldo, estoque, perfil)


@router.get("/perfil")
def obter_perfil(
    user: AuthUser = Depends(get_current_user),
    familia_id: str = None,
):
    """Retorna o perfil_familia (Mongo) usado pelos agentes de IA.

    Se não existir ainda, retorna 200 com defaults — assim a UI pode
    montar o formulário de configuração inicial sem 404."""
    familia_id = assert_mesma_familia(user, familia_id)
    try:
        doc = get_perfis_collection().find_one({"familia_id": familia_id})
    except Exception as e:
        logger.warning(f"MongoDB indisponivel em /perfil: {e}")
        doc = None
    if not doc:
        return {
            "familia_id": familia_id,
            "envelope_supermercado_id": None,
            "nome_familia": None,
            "num_membros": None,
            "cesta_basica_inegociavel": [],
            "restricoes_alimentares": [],
        }
    doc.pop("_id", None)
    return doc


@router.patch("/perfil")
def atualizar_perfil(
    payload: AtualizarPerfilRequest,
    user: AuthUser = Depends(get_current_user),
):
    """Cria/atualiza o perfil_familia. Só os campos não-nulos são gravados,
    então a UI pode patchear apenas o envelope_supermercado_id sem mexer
    no resto."""
    fam = assert_mesma_familia(user, payload.familia_id)
    set_fields = {
        k: (str(v) if k.endswith("_id") and v is not None else v)
        for k, v in payload.model_dump(exclude_none=True).items()
        if k != "familia_id"
    }
    if not set_fields:
        raise HTTPException(400, "Nenhum campo para atualizar")
    col = get_perfis_collection()
    col.update_one(
        {"familia_id": fam},
        {"$set": set_fields, "$setOnInsert": {"familia_id": fam}},
        upsert=True,
    )
    doc = col.find_one({"familia_id": fam}) or {}
    doc.pop("_id", None)
    return doc


@router.post("/notificacao-ifood", status_code=201)
def registrar_notificacao_ifood(
    payload: NotificacaoIfoodRequest,
    user: AuthUser = Depends(get_current_user),
):
    """Recebe compra capturada via notificação do iFood Benefícios e salva
    como compra pendente sem itens, aguardando confirmação do usuário."""
    from uuid import uuid4

    fam = assert_mesma_familia(user, str(payload.familia_id))
    data_compra = payload.data or datetime.now().strftime("%Y-%m-%d")
    notificado = para_iso(payload.notificado_em)
    quem = str(payload.usuario_id) if payload.usuario_id else user.id

    col = get_compras_collection()
    existente = achar_duplicata(col, fam, payload.estabelecimento, payload.valor, notificado)
    if existente:
        registrar_repeticao(col, existente, quem, notificado, data_compra)
        logger.info("ifood: duplicata ignorada familia=%s valor=%.2f", fam, payload.valor)
        return {"status": "duplicata_ignorada"}

    compra_id = str(uuid4())
    doc = {
        "compra_id": compra_id,
        "familia_id": fam,
        "data_compra": f"{data_compra}T00:00:00",
        "supermercado": payload.estabelecimento,
        "valor_total": payload.valor,
        "fonte": "ifood",
        "usuario_id": quem,  # quem gastou
        "status_integracao": "pendente",
        "transacao_supabase_id": None,
        "itens": [],
        "notificado_em": notificado,
        "origens": [quem],
        "dispositivo": payload.dispositivo,
        "created_at": datetime.now().isoformat(),
    }
    col.insert_one(doc)
    anterior = ficar_com_a_mais_antiga(col, doc, notificado)
    if anterior:
        registrar_origem(col, anterior, quem)
        return {"status": "duplicata_ignorada"}
    logger.info("ifood: compra_id=%s familia=%s valor=%.2f", compra_id, fam, payload.valor)
    return {"compra_id": compra_id, "status": "pendente"}


@router.post("/notificacao-nubank", status_code=201)
def registrar_notificacao_nubank(
    payload: NotificacaoIfoodRequest,
    user: AuthUser = Depends(get_current_user),
):
    """Recebe compra/Pix capturado via notificação do Nubank.

    Roteamento por tipo:
    - pix_recebido → lança RECEITA direto (entrada de dinheiro).
    - compra / pix_enviado → cria compra pendente de envelope (gasto).
    Deduplica notificações repetidas (listener + bandeja) numa janela curta.
    """
    from uuid import uuid4

    fam = assert_mesma_familia(user, str(payload.familia_id))
    data_compra = payload.data or datetime.now().strftime("%Y-%m-%d")
    tipo = (payload.tipo or "compra").lower()

    # Pix recebido = receita: lança direto no Supabase, não vira compra pendente
    if tipo == "pix_recebido":
        db = get_supabase()
        data = {
            "valor": payload.valor,
            "tipo": "receita",
            "usuario_id": str(payload.usuario_id) if payload.usuario_id else user.id,
            "envelope_id": None,
            "descricao": ("Pix recebido" if payload.estabelecimento.strip().lower() == "pix recebido"
                          else f"Pix recebido de {payload.estabelecimento}"),
            "data": str(data_compra),
            "familia_id": fam,
            "forma_pagamento": "pix",
        }
        criada = lancar_pix_recebido(db, data, payload.estabelecimento)
        if criada is None:
            return {"status": "duplicata_ignorada", "tipo": "receita"}
        logger.info("nubank: receita (pix recebido) familia=%s valor=%.2f", fam, payload.valor)
        return {"status": "receita_lancada", "transacao": criada}

    # compra ou pix_enviado → compra pendente de envelope (gasto)
    col = get_compras_collection()
    notificado = para_iso(payload.notificado_em)
    quem = str(payload.usuario_id) if payload.usuario_id else user.id
    existente = achar_duplicata(col, fam, payload.estabelecimento, payload.valor, notificado)
    if existente:
        registrar_repeticao(col, existente, quem, notificado, data_compra)
        logger.info("nubank: duplicata ignorada familia=%s valor=%.2f", fam, payload.valor)
        return {"status": "duplicata_ignorada", "tipo": "compra"}

    compra_id = str(uuid4())
    doc = {
        "compra_id": compra_id,
        "familia_id": fam,
        "data_compra": f"{data_compra}T00:00:00",
        "supermercado": payload.estabelecimento,
        "valor_total": payload.valor,
        "fonte": "nubank",
        "usuario_id": str(payload.usuario_id) if payload.usuario_id else user.id,  # quem gastou
        "tipo_notificacao": tipo,  # compra | pix_enviado
        "status_integracao": "pendente",
        "transacao_supabase_id": None,
        "itens": [],
        "notificado_em": notificado,
        "origens": [quem],  # quem notificou (titular e cartão adicional, se os dois)
        "dispositivo": payload.dispositivo,
        "created_at": datetime.now().isoformat(),
    }
    col.insert_one(doc)
    anterior = ficar_com_a_mais_antiga(col, doc, notificado)
    if anterior:
        registrar_origem(col, anterior, quem)
        return {"status": "duplicata_ignorada", "tipo": "compra"}
    logger.info("nubank: compra_id=%s familia=%s valor=%.2f tipo=%s", compra_id, fam, payload.valor, tipo)
    return {"compra_id": compra_id, "status": "pendente"}


@router.post("/produtos/merge")
def merge_produtos(
    payload: MergeProdutoRequest,
    user: AuthUser = Depends(get_current_user),
):
    dic = get_dicionario_collection()
    manter = dic.find_one({"_id": _oid(payload.produto_manter_id)})
    remover = dic.find_one({"_id": _oid(payload.produto_remover_id)})
    if not manter or not remover:
        raise HTTPException(404, "Produto nao encontrado")
    # Garante que ambos os produtos pertencem à família do usuário
    if manter.get("familia_id") != user.familia_id or remover.get("familia_id") != user.familia_id:
        raise HTTPException(403, "Produto não pertence à sua família")

    sinonimos = list(set(manter.get("sinonimos_llm", []) + remover.get("sinonimos_llm", [])))
    preco = (manter.get("preco_medio", 0) + remover.get("preco_medio", 0)) / 2
    dic.update_one({"_id": manter["_id"]}, {"$set": {"sinonimos_llm": sinonimos, "preco_medio": preco}})
    dic.update_many(
        {"produto_ref_id": str(remover["_id"])},
        {"$set": {"produto_ref_id": str(manter["_id"])}}
    )
    dic.delete_one({"_id": remover["_id"]})
    return {"status": "merged", "produto_id": payload.produto_manter_id}


def _doc_to_compra(doc: dict) -> CompraExtraida:
    itens = []
    for i in doc.get("itens", []):
        itens.append(ItemExtraido(
            nome_original=i["nome_original"],
            nome_padronizado=i["nome_padronizado"],
            categoria=i["categoria"],
            quantidade=i["quantidade"],
            unidade=i["unidade"],
            valor_unitario=i["valor_unitario"],
            valor_total_item=i["valor_total_item"],
        ))
    return CompraExtraida(
        compra_id=doc["compra_id"],
        supermercado=doc["supermercado"],
        valor_total=doc["valor_total"],
        data_compra=datetime.fromisoformat(doc["data_compra"]),
        itens=itens,
        status_integracao=doc.get("status_integracao", "pendente"),
        fonte=doc.get("fonte"),
        forma_pagamento=forma_pagamento_da_compra(doc),
    )


def _oid(s: str):
    from bson.objectid import ObjectId
    try:
        return ObjectId(s)
    except Exception:
        return s
