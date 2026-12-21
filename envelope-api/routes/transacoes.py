from fastapi import APIRouter, Depends, HTTPException
from fastapi.responses import StreamingResponse
from database import get_supabase
from models import TransacaoCreate, ReceitaCreate, TransacaoUpdate
from auth import AuthUser, get_current_user, assert_mesma_familia, assert_mesmo_usuario
from datetime import datetime
import io
import csv

from parcelas_cartao import compromisso_da_parcelada, gravar_parcelas_ou_desfazer
router = APIRouter()


def _sync_mongo_cancelar(transacao_id: str) -> None:
    """Best-effort: quando uma transação Supabase é soft-deletada, marca a compra
    MongoDB correspondente como cancelada para evitar inconsistência de status."""
    try:
        from ia_compras.mongo_client import get_compras_collection
        get_compras_collection().update_one(
            {"transacao_supabase_id": transacao_id},
            {"$set": {"status_integracao": "cancelado_pelo_usuario", "transacao_supabase_id": None}},
        )
    except Exception:
        pass


def _sync_mongo_restaurar(transacao_id: str) -> None:
    """Best-effort: quando uma transação Supabase é restaurada da lixeira, volta o
    status da compra MongoDB para 'confirmado'."""
    try:
        from ia_compras.mongo_client import get_compras_collection
        get_compras_collection().update_one(
            {"status_integracao": "cancelado_pelo_usuario",
             "$or": [{"transacao_supabase_id": transacao_id}, {"transacao_supabase_id": None}]},
            {"$set": {"status_integracao": "confirmado", "transacao_supabase_id": transacao_id}},
        )
    except Exception:
        pass


@router.post("/")
def registrar_transacao(
    payload: TransacaoCreate,
    user: AuthUser = Depends(get_current_user),
):
    fam = assert_mesma_familia(user, payload.familia_id)
    usr = assert_mesmo_usuario(user, payload.usuario_id)
    db = get_supabase()
    data = {
        "valor": payload.valor, "tipo": payload.tipo,
        "usuario_id": usr,
        "envelope_id": str(payload.envelope_id) if payload.envelope_id else None,
        "descricao": payload.descricao, "data": str(payload.data),
        "familia_id": fam,
        "comprovante_url": payload.comprovante_url,
        "forma_pagamento": payload.forma_pagamento,
    }
    if payload.cartao_id:  # só envia a coluna quando há cartão (banco antigo sem a coluna segue funcionando)
        dono = db.table("cartoes").select("id").eq("id", str(payload.cartao_id)).eq("familia_id", fam).execute()
        if not dono.data:
            raise HTTPException(status_code=404, detail="Cartão não encontrado nesta família")
        data["cartao_id"] = str(payload.cartao_id)
    result = db.table("transacoes").insert(data).execute()
    criada = result.data[0]
    if payload.parcelas and payload.parcelas > 1 and payload.tipo == "despesa":
        gravar_parcelas_ou_desfazer(db, criada["id"], compromisso_da_parcelada(
            fam, payload.descricao_parcelada or payload.descricao or "Compra parcelada",
            payload.valor_parcela or payload.valor, payload.parcelas, str(payload.data)[:7],
            payload.mes_fatura_parcela2))
    return criada

@router.post("/receita")
def registrar_receita(
    payload: ReceitaCreate,
    user: AuthUser = Depends(get_current_user),
):
    """Atalho semântico: tipo sempre receita, envelope_id sempre null"""
    fam = assert_mesma_familia(user, payload.familia_id)
    usr = assert_mesmo_usuario(user, payload.usuario_id)
    db = get_supabase()
    data = {
        "valor": payload.valor, "tipo": "receita",
        "usuario_id": usr,
        "envelope_id": None,
        "descricao": payload.descricao, "data": str(payload.data),
        "familia_id": fam,
    }
    result = db.table("transacoes").insert(data).execute()
    return result.data[0]

@router.get("/extrato")
def extrato(
    user: AuthUser = Depends(get_current_user),
    familia_id: str = None, usuario_id: str = None, tipo: str = None,
    envelope_id: str = None, mes: str = None,
    q: str = None, valor_min: float = None, valor_max: float = None,
    data_inicio: str = None, data_fim: str = None,
    page: int = 1, limit: int = 30,
):
    # familia_id sempre derivado do JWT — query param é ignorado
    familia_id = assert_mesma_familia(user, familia_id)
    db = get_supabase()
    query = (db.table("transacoes")
             .select("*, usuarios(nome), envelopes(nome_envelope, emoji)")
             .order("data", desc=True)
             .eq("familia_id", familia_id)
             .is_("deleted_at", "null"))
    
    # Filtros Básicos
    if usuario_id:   query = query.eq("usuario_id", usuario_id)
    if tipo:         query = query.eq("tipo", tipo)
    if envelope_id:  query = query.eq("envelope_id", envelope_id)
    
    # Filtro de Texto (Busca)
    if q:            query = query.ilike("descricao", f"%{q}%")
    
    # Filtros de Valor
    if valor_min:    query = query.gte("valor", valor_min)
    if valor_max:    query = query.lte("valor", valor_max)
    
    # Filtros de Data
    if data_inicio:  query = query.gte("data", data_inicio)
    if data_fim:     query = query.lte("data", data_fim)
    
    # Fallback para Mês (se data_inicio/fim não vierem)
    if mes and not (data_inicio or data_fim):
        import calendar
        year, month = int(mes[:4]), int(mes[5:7])
        last_day = calendar.monthrange(year, month)[1]
        query = query.gte("data", f"{mes}-01").lte("data", f"{mes}-{last_day:02d}")
    
    # Paginação
    query = query.range((page-1)*limit, page*limit-1)
    
    return query.execute().data

@router.get("/export")
def exportar_extrato(
    user: AuthUser = Depends(get_current_user),
    familia_id: str = None, formato: str = "pdf",
    q: str = None, valor_min: float = None, valor_max: float = None,
    data_inicio: str = None, data_fim: str = None,
):
    familia_id = assert_mesma_familia(user, familia_id)
    db = get_supabase()
    query = db.table("transacoes").select("*, envelopes(nome_envelope), usuarios(nome)").eq("familia_id", familia_id).is_("deleted_at", "null").order("created_at", desc=True)
    
    if q: query = query.ilike("descricao", f"%{q}%")
    if valor_min: query = query.gte("valor", valor_min)
    if valor_max: query = query.lte("valor", valor_max)
    if data_inicio: query = query.gte("created_at", data_inicio)
    if data_fim: query = query.lte("created_at", f"{data_fim}T23:59:59")

    dados = query.execute().data

    if formato == "csv":
        output = io.StringIO()
        writer = csv.writer(output)
        writer.writerow(["Data", "Descrição", "Tipo", "Valor", "Envelope", "Usuário"])
        for d in dados:
            writer.writerow([d["created_at"][:10], d["descricao"], d["tipo"], d["valor"], d["envelopes"]["nome_envelope"] if d["envelopes"] else "-", d["usuarios"]["nome"]])
        
        output.seek(0)
        return StreamingResponse(io.BytesIO(output.getvalue().encode()), media_type="text/csv", headers={"Content-Disposition": f"attachment; filename=extrato_{familia_id}.csv"})

    else: # PDF
        from reportlab.lib.pagesizes import A4
        from reportlab.lib import colors
        from reportlab.platypus import SimpleDocTemplate, Table, TableStyle, Paragraph, Spacer
        from reportlab.lib.styles import getSampleStyleSheet
        buffer = io.BytesIO()
        doc = SimpleDocTemplate(buffer, pagesize=A4)
        elements = []
        styles = getSampleStyleSheet()
        
        elements.append(Paragraph("Relatório Financeiro — Nosso Bolso", styles['Title']))
        elements.append(Spacer(1, 12))
        
        table_data = [["DATA", "DESCRIÇÃO", "TIPO", "VALOR", "ENVELOPE", "QUEM"]]
        total_dsp = 0
        total_rec = 0
        
        for d in dados:
            v = d["valor"]
            if d["tipo"] == "despesa": total_dsp += v
            else: total_rec += v
            
            table_data.append([
                d["created_at"][:10],
                d["descricao"][:25],
                d["tipo"].upper(),
                f"R$ {v:,.2f}",
                d["envelopes"]["nome_envelope"][:15] if d["envelopes"] else "-",
                d["usuarios"]["nome"]
            ])

        t = Table(table_data)
        t.setStyle(TableStyle([
            ('BACKGROUND', (0, 0), (-1, 0), colors.HexColor("#0D0D0D")),
            ('TEXTCOLOR', (0, 0), (-1, 0), colors.whitesmoke),
            ('ALIGN', (0, 0), (-1, -1), 'CENTER'),
            ('FONTNAME', (0, 0), (-1, 0), 'Helvetica-Bold'),
            ('BOTTOMPADDING', (0, 0), (-1, 0), 12),
            ('GRID', (0, 0), (-1, -1), 0.5, colors.grey)
        ]))
        elements.append(t)
        elements.append(Spacer(1, 24))
        elements.append(Paragraph(f"<b>Total Despesas:</b> R$ {total_dsp:,.2f}", styles['Normal']))
        elements.append(Paragraph(f"<b>Total Receitas:</b> R$ {total_rec:,.2f}", styles['Normal']))
        elements.append(Paragraph(f"<b>Saldo Período:</b> R$ {(total_rec - total_dsp):,.2f}", styles['Normal']))

        doc.build(elements)
        buffer.seek(0)
        return StreamingResponse(buffer, media_type="application/pdf", headers={"Content-Disposition": f"attachment; filename=extrato_{familia_id}.pdf"})

@router.put("/{transacao_id}")
@router.patch("/{transacao_id}")
def editar_transacao(
    transacao_id: str,
    payload: TransacaoUpdate,
    user: AuthUser = Depends(get_current_user),
    familia_id: str = None,
):
    familia_id = assert_mesma_familia(user, familia_id)
    db = get_supabase()
    # Criar dict apenas com campos não-nulos
    update_data = {k: v for k, v in payload.model_dump().items() if v is not None}
    
    if not update_data:
        raise HTTPException(status_code=400, detail="Nenhum campo para atualizar")

    if 'envelope_id' in update_data:
        update_data['envelope_id'] = str(update_data['envelope_id']) if update_data['envelope_id'] else None

    if 'data' in update_data:
        update_data['data'] = str(update_data['data'])

    # Trocar a forma ou o cartão: o gatilho reverte o lançamento antigo e aplica o novo.
    if 'cartao_id' in update_data:
        update_data['cartao_id'] = str(update_data['cartao_id'])
    if update_data.pop('limpar_cartao', None) or update_data.get('forma_pagamento') not in (None, 'credito'):
        update_data['cartao_id'] = None

    # BOLA Fix: Sempre incluir familia_id em operações de escrita
    result = db.table("transacoes").update(update_data) \
        .eq("id", transacao_id) \
        .eq("familia_id", familia_id).execute()
    
    if not result.data:
        raise HTTPException(status_code=404, detail="Transação não encontrada ou acesso negado")
        
    return result.data[0]

@router.delete("/{transacao_id}")
def excluir_transacao(
    transacao_id: str,
    user: AuthUser = Depends(get_current_user),
    familia_id: str = None,
):
    familia_id = assert_mesma_familia(user, familia_id)
    db = get_supabase()
    # Soft delete (SPEC-11)
    result = db.table("transacoes").update({"deleted_at": datetime.now().isoformat()}) \
        .eq("id", transacao_id) \
        .eq("familia_id", familia_id).execute()
    
    if not result.data:
        raise HTTPException(status_code=404, detail="Transação não encontrada ou acesso negado")
    _sync_mongo_cancelar(transacao_id)
    return {"status": "success", "message": "Transação movida para a lixeira"}

@router.get("/lixeira")
def listar_lixeira(
    user: AuthUser = Depends(get_current_user),
    familia_id: str = None,
):
    familia_id = assert_mesma_familia(user, familia_id)
    db = get_supabase()
    return db.table("transacoes").select("*, envelopes(nome_envelope)") \
        .eq("familia_id", familia_id) \
        .not_.is_("deleted_at", "null") \
        .order("deleted_at", desc=True).execute().data

@router.post("/{transacao_id}/restaurar")
def restaurar_transacao(
    transacao_id: str,
    user: AuthUser = Depends(get_current_user),
    familia_id: str = None,
):
    familia_id = assert_mesma_familia(user, familia_id)
    db = get_supabase()
    result = db.table("transacoes").update({"deleted_at": None}) \
        .eq("id", transacao_id) \
        .eq("familia_id", familia_id).execute()
        
    if not result.data:
        raise HTTPException(status_code=404, detail="Não foi possível restaurar")
    _sync_mongo_restaurar(transacao_id)
    return {"status": "success", "message": "Transação restaurada"}

@router.delete("/{transacao_id}/permanente")
def excluir_permanente(
    transacao_id: str,
    user: AuthUser = Depends(get_current_user),
    familia_id: str = None,
):
    """Hard delete: remove definitivamente a transação (só da lixeira) E limpa o
    vínculo no MongoDB, evitando compra órfã. Exige que já esteja soft-deletada."""
    familia_id = assert_mesma_familia(user, familia_id)
    db = get_supabase()
    result = db.table("transacoes").delete() \
        .eq("id", transacao_id) \
        .eq("familia_id", familia_id) \
        .not_.is_("deleted_at", "null").execute()

    if not result.data:
        raise HTTPException(
            status_code=404,
            detail="Transação não encontrada na lixeira ou acesso negado",
        )
    _sync_mongo_cancelar(transacao_id)
    return {"status": "success", "message": "Transação excluída permanentemente"}
