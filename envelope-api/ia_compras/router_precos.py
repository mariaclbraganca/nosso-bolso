"""Preços que a família já pagou, para saber se o de hoje está bom."""
from datetime import datetime, timedelta, timezone

from fastapi import APIRouter, Depends

from auth import AuthUser, get_current_user
from ia_compras.mongo_client import get_compras_collection
from ia_cuidar import precos

router = APIRouter()


@router.get("/precos")
def precos_da_casa(user: AuthUser = Depends(get_current_user)):
    compras = get_compras_collection().find(
        {"familia_id": user.familia_id, "status_integracao": {"$ne": "cancelado"}, "itens.0": {"$exists": True}},
        {"data_compra": 1, "itens": 1},
    ).sort("data_compra", -1).limit(200)
    return precos.montar(list(compras), (datetime.now(timezone.utc) - timedelta(hours=3)).date())
