"""Lixeira das transações: listar, restaurar e apagar de vez."""
from fastapi import APIRouter, Depends, HTTPException

import parcelas_acompanham as parcelas
from auth import AuthUser, assert_mesma_familia, get_current_user
from database import get_supabase
from ia_financeiro.parcelas_vinculo import esquecer
from transacao_sincronia import com_vinculo, sync_mongo_cancelar, sync_mongo_restaurar, voltar_atras

router = APIRouter()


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
    antes, elo = com_vinculo(db, familia_id, transacao_id)
    result = db.table("transacoes").update({"deleted_at": None}) \
        .eq("id", transacao_id) \
        .eq("familia_id", familia_id).execute()
        
    if not result.data:
        raise HTTPException(status_code=404, detail="Não foi possível restaurar")
    if elo:
        try:
            parcelas.voltar(db, familia_id, transacao_id, elo)
        except Exception as exc:
            voltar_atras(db, familia_id, antes, ["deleted_at"], exc)
    sync_mongo_restaurar(transacao_id)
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
    esquecer(familia_id, transacao_id)
    sync_mongo_cancelar(transacao_id)
    return {"status": "success", "message": "Transação excluída permanentemente"}
