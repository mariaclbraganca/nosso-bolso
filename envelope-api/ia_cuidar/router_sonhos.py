"""Os sonhos da família: cada um com um próximo passo pequeno. Sonho que custa
dinheiro usa os objetivos que já existem em Planejar; aqui fica só o passo."""
from __future__ import annotations

from datetime import datetime, timezone

from fastapi import APIRouter, Depends, HTTPException

from auth import AuthUser, get_current_user
from ia_cuidar.colecoes import casa_col
from ia_cuidar.regras import chave_valida

router = APIRouter(prefix="/sonhos", tags=["cuidar"])
MAXIMO = 30


def validar_sonho(dados: dict) -> dict:
    """{nome, passo, feitos: [passos já dados], meta: id do objetivo com valor}"""
    if set(dados) - {"nome", "passo", "feitos", "meta"}:
        raise ValueError("Campo desconhecido")
    nome, passo, meta = (dados.get(k) or "" for k in ("nome", "passo", "meta"))
    if any(not isinstance(x, str) for x in (nome, passo, meta)) or not nome.strip():
        raise ValueError("Escreva o nome do sonho")
    feitos = dados.get("feitos") or []
    if not isinstance(feitos, list) or any(not isinstance(f, str) for f in feitos):
        raise ValueError("Passos inválidos")
    return {"nome": nome.strip()[:60], "passo": passo.strip()[:120], "meta": meta[:40], "feitos": [f[:120] for f in feitos[-20:]]}


def _conferir(funcao, valor):
    try:
        return funcao(valor)
    except ValueError as erro:
        raise HTTPException(status_code=422, detail=str(erro))


def _guardados(user: AuthUser) -> dict:
    return (casa_col().find_one({"familia_id": user.familia_id}, {"sonhos": 1}) or {}).get("sonhos") or {}


@router.get("")
def ler(user: AuthUser = Depends(get_current_user)):
    return [{"chave": k, **{c: v for c, v in s.items() if c != "em"}} for k, s in sorted(_guardados(user).items(), key=lambda x: str(x[1].get("em")))]


@router.put("/{chave}")
def guardar(chave: str, payload: dict, user: AuthUser = Depends(get_current_user)):
    chave, sonho, antes = _conferir(chave_valida, chave), _conferir(validar_sonho, payload), _guardados(user)
    if chave not in antes and len(antes) >= MAXIMO:
        raise HTTPException(status_code=422, detail=f"Dá para guardar até {MAXIMO} sonhos. Apague um para pôr outro.")
    em = (antes.get(chave) or {}).get("em") or datetime.now(timezone.utc).isoformat()
    casa_col().update_one({"familia_id": user.familia_id}, {"$set": {f"sonhos.{chave}": {**sonho, "em": em}}}, upsert=True)
    return {"status": "guardado"}


@router.delete("/{chave}")
def apagar(chave: str, user: AuthUser = Depends(get_current_user)):
    casa_col().update_one({"familia_id": user.familia_id}, {"$unset": {f"sonhos.{_conferir(chave_valida, chave)}": ""}})
    return {"status": "apagado"}
