"""O que acaba e a casa repõe, fora a comida."""
from datetime import datetime, timedelta, timezone

from fastapi import APIRouter, Depends, HTTPException

from auth import AuthUser, get_current_user
from ia_compras.mongo_client import get_compras_collection
from ia_cuidar import reposicao
from ia_cuidar.colecoes import casa_col

router = APIRouter()


@router.get("/reposicao")
def ler(user: AuthUser = Depends(get_current_user)):
    compras = get_compras_collection().find(
        {"familia_id": user.familia_id, "status_integracao": {"$ne": "cancelado"}, "itens.0": {"$exists": True}},
        {"data_compra": 1, "itens": 1},
    ).sort("data_compra", -1).limit(200)
    casa = casa_col().find_one({"familia_id": user.familia_id}, {"reposicao": 1}) or {}
    return {"produtos": reposicao.montar(list(compras), casa.get("reposicao") or {}, (datetime.now(timezone.utc) - timedelta(hours=3)).date())}


@router.put("/reposicao/{chave}")
def marcar(chave: str, payload: dict, user: AuthUser = Depends(get_current_user)):
    """Troca o que a família disse do produto. Desfazer é mandar o de antes."""
    try:
        marca = reposicao.validar_marca(chave, payload)
    except ValueError as erro:
        raise HTTPException(status_code=422, detail=str(erro))
    casa_col().update_one({"familia_id": user.familia_id}, {"$set": {f"reposicao.{chave}": marca}} if marca else {"$unset": {f"reposicao.{chave}": ""}}, upsert=True)
    return {"status": "guardado"}
