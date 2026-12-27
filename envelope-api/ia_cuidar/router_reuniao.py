"""A reunião de domingo. O dinheiro vem dos lançamentos, no próprio app."""
from __future__ import annotations

from datetime import datetime, timedelta, timezone

from fastapi import APIRouter, Depends, HTTPException

from auth import AuthUser, get_current_user
from ia_compras.mongo_client import get_compras_collection
from ia_cuidar import regras, reuniao
from ia_cuidar.colecoes import casa_col, dia_col
from ia_cuidar.router_casa import _moradores
from ia_cuidar.router_familia import de_fora

router = APIRouter(prefix="/reuniao", tags=["cuidar"])
MAXIMO = 60


def _hoje():
    return (datetime.now(timezone.utc) - timedelta(hours=3)).date()


def _conferir(funcao, *args):
    try:
        return funcao(*args)
    except ValueError as erro:
        raise HTTPException(status_code=422, detail=str(erro))


def _guardado(user: AuthUser) -> dict:
    return (casa_col().find_one({"familia_id": user.familia_id}, {"reuniao": 1}) or {}).get("reuniao") or {}


def _mudar(user: AuthUser, pedido: dict) -> dict:
    casa_col().update_one({"familia_id": user.familia_id}, pedido, upsert=True)
    return {"status": "guardado"}


@router.get("")
def ler(user: AuthUser = Depends(get_current_user)):
    hoje, r = _hoje(), _guardado(user)
    inicio = (hoje - timedelta(days=6)).isoformat()
    compras = get_compras_collection().find(
        {"familia_id": user.familia_id, "status_integracao": {"$ne": "cancelado"}},
        {"data_compra": 1, "itens.nome_padronizado": 1, "itens.nome_original": 1, "itens.status_consumo": 1},
    ).sort("data_compra", -1).limit(60)
    dias = list(dia_col().find({"familia_id": user.familia_id, "data": {"$gte": inicio, "$lte": hoje.isoformat()}},
                               {"_id": 0, "membro_id": 1, "treinos": 1}))
    casa = _moradores(user)
    fora = de_fora(user, casa)
    mostra = {i for i, em in (r.get("mostrar") or {}).items() if i in casa and str(em) >= inicio}
    de = lambda i: reuniao.movimento([d for d in dias if d["membro_id"] == i])  # noqa: E731
    return {
        "hora": r.get("hora") or 18, "mudou": r.get("mudou"),
        "combinados": reuniao.combinados_visiveis(r.get("combinados") or {}, hoje),
        "comida": reuniao.comida(list(compras), hoje), "movimento": reuniao.movimento([d for d in dias if d["membro_id"] not in fora]),
        "eu": {"id": user.id, "mostra": user.id in mostra, **de(user.id)},
        "outros": [{"nome": casa[i], **de(i)} for i in sorted(mostra) if i != user.id],
        "moradores": [{"id": i, "nome": n} for i, n in casa.items()],
        "semanas": [{"data": k, **v} for k, v in sorted((r.get("semanas") or {}).items(), reverse=True)],
    }


@router.patch("")
def ajustar(payload: dict, user: AuthUser = Depends(get_current_user)):
    dados = _conferir(reuniao.validar_ajuste, payload)
    return _mudar(user, {"$set": {f"reuniao.{k}": v for k, v in dados.items()}})


@router.put("/mostrar")
def mostrar(payload: dict, user: AuthUser = Depends(get_current_user)):
    """Só a própria pessoa mostra ou esconde a semana dela. Vale até o domingo seguinte."""
    if set(payload) != {"sim"} or not isinstance(payload["sim"], bool):
        raise HTTPException(status_code=422, detail="Diga se quer mostrar")
    campo = f"reuniao.mostrar.{user.id}"
    return _mudar(user, {"$set": {campo: _hoje().isoformat()}} if payload["sim"] else {"$unset": {campo: ""}})


@router.put("/combinados/{chave}")
def guardar_combinado(chave: str, payload: dict, user: AuthUser = Depends(get_current_user)):
    chave = _conferir(regras.chave_valida, chave)
    dados, antes = _conferir(reuniao.validar_combinado, payload, set(_moradores(user))), _guardado(user).get("combinados") or {}
    if chave not in antes and len(antes) >= MAXIMO:
        velho = min(antes, key=lambda k: str(antes[k].get("em")))
        _mudar(user, {"$unset": {f"reuniao.combinados.{velho}": ""}})
    em = (antes.get(chave) or {}).get("em") or _hoje().isoformat()
    return _mudar(user, {"$set": {f"reuniao.combinados.{chave}": {**dados, "em": em}}})


@router.delete("/combinados/{chave}")
def tirar_combinado(chave: str, user: AuthUser = Depends(get_current_user)):
    return _mudar(user, {"$unset": {f"reuniao.combinados.{_conferir(regras.chave_valida, chave)}": ""}})


@router.put("/semanas/{data}")
def guardar_semana(data: str, payload: dict, user: AuthUser = Depends(get_current_user)):
    """O retrato de quando a reunião terminou. Guardar de novo no mesmo dia corrige."""
    data, retrato, r = _conferir(regras.data_valida, data), _conferir(reuniao.validar_semana, payload), ler(user)
    retrato |= {"industrializadas": r["comida"]["agora"][2], "movimentos": sum(r["movimento"].values())}
    return _mudar(user, {"$set": {"reuniao.semanas": reuniao.so_recentes({**(_guardado(user).get("semanas") or {}), data: retrato})}})
