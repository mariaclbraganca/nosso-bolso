"""Módulo Cuidar: o que cada pessoa guarda sobre si.

Perfil, dia e exames são ÍNTIMOS: a pessoa vem sempre do token, nunca de um
parâmetro. Nenhum outro membro da família consegue ler nem alterar.
Só o caderno de receitas é da família.
"""
from __future__ import annotations

from datetime import datetime, timezone

from fastapi import APIRouter, Depends, HTTPException, Query

from auth import AuthUser, get_current_user
from ia_cuidar import regras
from ia_cuidar.colecoes import dia_col, exames_col, perfil_col, receitas_col

router = APIRouter(tags=["cuidar"])


def _agora() -> datetime:
    return datetime.now(timezone.utc)


def _conferir(funcao, *args):
    try:
        return funcao(*args)
    except ValueError as erro:
        raise HTTPException(status_code=422, detail=str(erro))


def _dono(user: AuthUser) -> dict:
    return {"membro_id": user.id}


@router.get("/perfil")
def ler_perfil(user: AuthUser = Depends(get_current_user)):
    doc = perfil_col().find_one(_dono(user), {"_id": 0, "membro_id": 0, "familia_id": 0})
    return doc or {}


@router.patch("/perfil")
def guardar_perfil(payload: dict, user: AuthUser = Depends(get_current_user)):
    """Troca só as seções enviadas; as outras ficam como estão."""
    secoes = _conferir(regras.so_permitidos, payload, regras.SECOES_PERFIL)
    perfil_col().update_one(
        _dono(user),
        {"$set": {**secoes, "familia_id": user.familia_id, "atualizado_em": _agora()}},
        upsert=True,
    )
    return {"status": "guardado"}


@router.get("/dias")
def ler_dias(de: str = Query(...), ate: str = Query(...), user: AuthUser = Depends(get_current_user)):
    de, ate = _conferir(regras.periodo, de, ate)
    return list(dia_col().find(
        {**_dono(user), "data": {"$gte": de, "$lte": ate}},
        {"_id": 0, "membro_id": 0, "familia_id": 0},
    ).sort("data", 1))


@router.patch("/dias/{data}")
def guardar_dia(data: str, payload: dict, user: AuthUser = Depends(get_current_user)):
    data = _conferir(regras.data_valida, data)
    campos = _conferir(regras.validar_dia, payload)
    dia_col().update_one(
        {**_dono(user), "data": data},
        {"$set": {**campos, "familia_id": user.familia_id, "atualizado_em": _agora()}},
        upsert=True,
    )
    return {"status": "guardado", "data": data}


@router.get("/exames")
def ler_exames(user: AuthUser = Depends(get_current_user)):
    return list(exames_col().find(_dono(user), {"_id": 0, "membro_id": 0}).sort("data", 1))


@router.put("/exames")
def guardar_exame(payload: dict, user: AuthUser = Depends(get_current_user)):
    """Um exame por data de coleta. Guardar de novo a mesma data corrige."""
    exame = _conferir(regras.validar_exame, payload)
    exames_col().update_one(
        {**_dono(user), "data": exame["data"]},
        {"$set": {"itens": exame["itens"], "atualizado_em": _agora()}},
        upsert=True,
    )
    return {"status": "guardado", "data": exame["data"]}


@router.delete("/exames/{data}")
def apagar_exame(data: str, user: AuthUser = Depends(get_current_user)):
    data = _conferir(regras.data_valida, data)
    if not exames_col().delete_one({**_dono(user), "data": data}).deleted_count:
        raise HTTPException(status_code=404, detail="Exame não encontrado")
    return {"status": "apagado"}


@router.get("/receitas")
def ler_receitas(user: AuthUser = Depends(get_current_user)):
    return list(receitas_col().find(
        {"familia_id": user.familia_id}, {"_id": 0, "familia_id": 0},
    ).sort("nome", 1))


def _chave(chave: str) -> str:
    return _conferir(regras.chave_valida, chave)


@router.put("/receitas/{chave}")
def guardar_receita(chave: str, payload: dict, user: AuthUser = Depends(get_current_user)):
    """A chave nasce no celular: repetir o envio não duplica a receita."""
    dados = _conferir(regras.validar_receita, payload)
    receitas_col().update_one(
        {"familia_id": user.familia_id, "chave": _chave(chave)},
        {"$set": {**dados, "atualizado_em": _agora()}, "$setOnInsert": {"criado_por": user.id}},
        upsert=True,
    )
    return {"status": "guardado", "chave": chave}


@router.delete("/receitas/{chave}")
def apagar_receita(chave: str, user: AuthUser = Depends(get_current_user)):
    filtro = {"familia_id": user.familia_id, "chave": _chave(chave)}
    if not receitas_col().delete_one(filtro).deleted_count:
        raise HTTPException(status_code=404, detail="Receita não encontrada")
    return {"status": "apagado"}
