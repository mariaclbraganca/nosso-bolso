"""Cartão escolhido numa compra: só vale se for da própria família."""
from fastapi import HTTPException


def cartao_da_familia(db, cartao_id, familia_id: str) -> str:
    dono = db.table("cartoes").select("id").eq("id", str(cartao_id)).eq("familia_id", familia_id).execute()
    if not dono.data:
        raise HTTPException(status_code=404, detail="Cartão não encontrado nesta família")
    return str(cartao_id)
