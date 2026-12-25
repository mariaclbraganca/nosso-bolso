from fastapi import APIRouter, Depends, HTTPException
from database import get_supabase
from models import TransacaoCreate, ReceitaCreate, TransacaoUpdate
from auth import AuthUser, get_current_user, assert_mesma_familia, assert_mesmo_usuario
from datetime import datetime

import parcelas_acompanham as parcelas
from parcelas_cartao import compromisso_da_parcelada, gravar_parcelas_ou_desfazer
from transacao_sincronia import com_vinculo, sync_mongo_cancelar, voltar_atras
router = APIRouter()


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

    antes, elo = com_vinculo(db, familia_id, transacao_id)
    # BOLA Fix: Sempre incluir familia_id em operações de escrita
    result = db.table("transacoes").update(update_data) \
        .eq("id", transacao_id) \
        .eq("familia_id", familia_id).execute()
    
    if not result.data:
        raise HTTPException(status_code=404, detail="Transação não encontrada ou acesso negado")

    depois = result.data[0]
    if elo:
        try:
            depois["parcelas_futuras"] = parcelas.compra_editada(db, familia_id, antes, depois, elo)
        except Exception as exc:
            voltar_atras(db, familia_id, antes, update_data, exc)
    return depois

@router.delete("/{transacao_id}")
def excluir_transacao(
    transacao_id: str,
    user: AuthUser = Depends(get_current_user),
    familia_id: str = None,
):
    familia_id = assert_mesma_familia(user, familia_id)
    db = get_supabase()
    antes, elo = com_vinculo(db, familia_id, transacao_id)
    # Soft delete (SPEC-11)
    result = db.table("transacoes").update({"deleted_at": datetime.now().isoformat()}) \
        .eq("id", transacao_id) \
        .eq("familia_id", familia_id).execute()
    
    if not result.data:
        raise HTTPException(status_code=404, detail="Transação não encontrada ou acesso negado")
    if elo:
        try:
            parcelas.sair(db, familia_id, transacao_id, elo)
        except Exception as exc:
            voltar_atras(db, familia_id, antes, ["deleted_at"], exc)
    sync_mongo_cancelar(transacao_id)
    return {"status": "success", "message": "Transação movida para a lixeira"}
