"""Recados curtos para a casa e o que cada pessoa escolheu mostrar agora."""
from __future__ import annotations

from datetime import datetime, timedelta, timezone

from bson import ObjectId
from bson.errors import InvalidId
from fastapi import APIRouter, Depends, HTTPException

from auth import AuthUser, get_current_user
from database import get_supabase
from ia_cuidar import regras_casa
from ia_cuidar.colecoes import casa_col, recados_col

router = APIRouter(prefix="/recados", tags=["cuidar"])
HORAS_DO_ESTADO = 12


def agora() -> datetime:
    return datetime.now(timezone.utc)


def moradores(user: AuthUser) -> dict[str, str]:
    linhas = get_supabase().table("usuarios").select("id, nome").eq("familia_id", user.familia_id).execute().data or []
    return {str(m["id"]): str(m.get("nome") or "").split(" ")[0] or "Alguém da família" for m in linhas}


def conferir(funcao, valor):
    try:
        return funcao(valor)
    except ValueError as erro:
        raise HTTPException(status_code=422, detail=str(erro))


@router.get("")
def ler(user: AuthUser = Depends(get_current_user)):
    casa = moradores(user)
    estados = (casa_col().find_one({"familia_id": user.familia_id}, {"estados": 1}) or {}).get("estados") or {}
    desde = (agora() - timedelta(hours=HORAS_DO_ESTADO)).isoformat()
    valem = {i: e for i, e in estados.items() if i in casa and e.get("estado") and e.get("em", "") >= desde}
    meus = recados_col().find({"familia_id": user.familia_id, "para": user.id}).sort("em", -1).limit(30)
    return {
        "eu": (valem.get(user.id) or {}).get("estado") or "",
        "estados": [{"nome": casa[i], "estado": e["estado"], "em": e["em"]} for i, e in valem.items() if i != user.id],
        "recados": [{"id": str(r["_id"]), "tipo": r["tipo"], "nome": r["nome"], "dados": r["dados"], "em": r["em"].replace(tzinfo=timezone.utc).isoformat()} for r in meus],
        "moradores": [{"id": i, "nome": n} for i, n in casa.items() if i != user.id],
    }


@router.put("/estado")
def mudar_estado(payload: dict, user: AuthUser = Depends(get_current_user)):
    estado, campo = conferir(regras_casa.validar_estado, payload), f"estados.{user.id}"
    muda = {"$set": {campo: {"estado": estado, "em": agora().isoformat()}}} if estado else {"$unset": {campo: ""}}
    casa_col().update_one({"familia_id": user.familia_id}, muda, upsert=True)
    return {"status": "guardado"}


@router.post("")
def mandar(payload: dict, user: AuthUser = Depends(get_current_user)):
    r, casa = conferir(regras_casa.validar_recado, payload), moradores(user)
    outros = [i for i in casa if i != user.id]
    para = outros if r["para"] is None else [i for i in dict.fromkeys(r["para"]) if i in outros]
    if not para:
        raise HTTPException(status_code=422, detail="Não há mais ninguém na casa para receber")
    dia = (agora() - timedelta(hours=3)).date().isoformat()
    for i in para:
        # Repetir o envio do mesmo recado não cria outro.
        recados_col().update_one(
            {"familia_id": user.familia_id, "de": user.id, "para": i, "tipo": r["tipo"], "dados": r["dados"], "dia": dia},
            {"$setOnInsert": {"nome": casa.get(user.id, "Alguém da família"), "em": agora()}}, upsert=True)
    return {"status": "enviado", "para": len(para)}


@router.delete("/{recado}")
def visto(recado: str, user: AuthUser = Depends(get_current_user)):
    try:
        chave = ObjectId(recado)
    except InvalidId:
        raise HTTPException(status_code=422, detail="Identificação inválida")
    recados_col().delete_one({"_id": chave, "familia_id": user.familia_id, "para": user.id})
    return {"status": "visto"}
