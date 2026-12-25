"""O que anda junto com uma transação: a compra capturada (MongoDB) e as parcelas futuras."""
from fastapi import HTTPException

import parcelas_acompanham as parcelas


def com_vinculo(db, fam: str, transacao_id: str) -> tuple[dict, dict | None]:
    """A transação como está e, se for compra parcelada, o vínculo das parcelas."""
    achada = db.table("transacoes").select("*").eq("id", transacao_id).eq("familia_id", fam).execute().data
    if not achada:
        raise HTTPException(status_code=404, detail="Transação não encontrada ou acesso negado")
    return achada[0], parcelas.buscar_vinculo(fam, achada[0])


def voltar_atras(db, fam: str, antes: dict, campos, exc: Exception):
    """Compra e parcelas mudam juntas: se as parcelas falharem, a compra volta."""
    db.table("transacoes").update({k: antes.get(k) for k in campos}) \
        .eq("id", antes["id"]).eq("familia_id", fam).execute()
    raise HTTPException(500, "Não consegui corrigir as parcelas desta compra; nada mudou. Tente de novo.") from exc


def sync_mongo_cancelar(transacao_id: str) -> None:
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


def sync_mongo_restaurar(transacao_id: str) -> None:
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
