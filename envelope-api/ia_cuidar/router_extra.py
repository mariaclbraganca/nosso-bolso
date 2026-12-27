"""Conteúdo liberado para uma pessoa só. O id vem do token; para quem não tem
nada liberado a resposta é vazia, igual à de um servidor sem novidade."""
from __future__ import annotations

import re

from fastapi import APIRouter, Depends, HTTPException, Response
from gridfs import GridFSBucket

from auth import AuthUser, get_current_user
from ia_compras.mongo_client import get_sync_db
from ia_cuidar.colecoes import extras_col

router = APIRouter(prefix="/extra", tags=["cuidar"])
BALDE = "cuidar_extras_arquivos"
TIPOS = {"mp4": "video/mp4", "ogg": "audio/ogg", "webp": "image/webp"}


def nome_valido(nome: str) -> str:
    if not re.fullmatch(r"[a-z0-9_-]{1,40}\.(mp4|ogg|webp)", nome or ""):
        raise ValueError("Arquivo inválido")
    return nome


@router.get("")
def ler(user: AuthUser = Depends(get_current_user)):
    return (extras_col().find_one({"membro_id": user.id}, {"_id": 0, "conteudo": 1}) or {}).get("conteudo") or {}


@router.get("/arquivo/{nome}")
def arquivo(nome: str, user: AuthUser = Depends(get_current_user)):
    try:
        nome = nome_valido(nome)
    except ValueError as erro:
        raise HTTPException(status_code=422, detail=str(erro))
    if not extras_col().count_documents({"membro_id": user.id}, limit=1):
        raise HTTPException(status_code=404, detail="Não encontrado")
    achado = next(iter(GridFSBucket(get_sync_db(), BALDE).find({"filename": nome}).sort("uploadDate", -1).limit(1)), None)
    if achado is None:
        raise HTTPException(status_code=404, detail="Não encontrado")
    return Response(achado.read(), media_type=TIPOS[nome.rsplit(".", 1)[1]], headers={"Cache-Control": "private, max-age=2592000"})
