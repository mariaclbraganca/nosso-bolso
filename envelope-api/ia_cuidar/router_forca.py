"""Uma força para a família: um recado de carinho por dia, sem dizer o que
a pessoa está fazendo nem como está indo."""
from __future__ import annotations

from datetime import date

from fastapi import APIRouter, Depends

from auth import AuthUser, get_current_user
from database import get_supabase
from ia_cuidar.colecoes import forcas_col

router = APIRouter(tags=["cuidar"])


@router.post("/forca")
def mandar(user: AuthUser = Depends(get_current_user)):
    casa = get_supabase().table("usuarios").select("id, nome").eq("familia_id", user.familia_id).execute().data or []
    nome = next((str(m.get("nome") or "") for m in casa if str(m["id"]) == user.id), "").split(" ")[0]
    hoje = date.today().isoformat()
    outros = [str(m["id"]) for m in casa if str(m["id"]) != user.id]
    for para in outros:
        forcas_col().update_one(
            {"de": user.id, "para": para, "data": hoje},
            {"$setOnInsert": {"familia_id": user.familia_id, "nome": nome or "Alguém da família"}},
            upsert=True,
        )
    return {"status": "enviada", "para": len(outros)}


@router.get("/forca")
def receber(user: AuthUser = Depends(get_current_user)):
    """Quem mandou uma força hoje e se eu já mandei a minha."""
    hoje = date.today().isoformat()
    nomes = [f["nome"] for f in forcas_col().find({"para": user.id, "data": hoje})]
    return {"de": nomes, "mandei": forcas_col().count_documents({"de": user.id, "data": hoje}) > 0}
