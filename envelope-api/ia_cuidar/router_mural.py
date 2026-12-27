"""O mural da família: a foto e a frase que a pessoa quis mostrar. Some em 30
dias, ou antes, quando ela tirar. A foto original fica com ela."""
from __future__ import annotations

from datetime import timedelta, timezone

from fastapi import APIRouter, Depends, HTTPException, Response
from gridfs import GridFSBucket

from auth import AuthUser, get_current_user
from ia_compras.mongo_client import get_sync_db
from ia_cuidar import regras_casa
from ia_cuidar.colecoes import mural_col
from ia_cuidar.regras import chave_valida
from ia_cuidar.router_recados import agora, conferir, moradores

router = APIRouter(prefix="/mural", tags=["cuidar"])
DIAS, MAXIMO = 30, 200


def fotos() -> GridFSBucket:
    return GridFSBucket(get_sync_db(), "cuidar_mural_fotos")


def tirar(filtro: dict) -> int:
    """Apaga os posts e as fotos deles."""
    achados = list(mural_col().find(filtro, {"chave": 1, "familia_id": 1}))
    for p in achados:
        for f in fotos().find({"filename": p["chave"], "metadata.familia_id": p["familia_id"]}):
            fotos().delete(f._id)
        mural_col().delete_one({"_id": p["_id"]})
    return len(achados)


@router.get("")
def ler(user: AuthUser = Depends(get_current_user)):
    limite = agora() - timedelta(days=DIAS)
    tirar({"familia_id": user.familia_id, "em": {"$lt": limite}})
    l = [regras_casa.post_para(p, user.id) for p in mural_col().find({"familia_id": user.familia_id, "em": {"$gte": limite}}).sort("em", -1).limit(MAXIMO)]
    return [{**p, "em": p["em"].replace(tzinfo=timezone.utc).isoformat()} for p in l]


@router.put("/{chave}")
def por(chave: str, payload: dict, user: AuthUser = Depends(get_current_user)):
    """A chave nasce no celular: repetir o envio não duplica."""
    chave, p = conferir(chave_valida, chave), conferir(regras_casa.validar_post, payload)
    if mural_col().find_one({"chave": chave}, {"_id": 1}):
        return {"status": "guardado"}
    if mural_col().count_documents({"familia_id": user.familia_id}) >= MAXIMO:
        raise HTTPException(status_code=422, detail="O mural está cheio. Tire uma foto antiga para pôr outra.")
    if p["foto"]:
        fotos().upload_from_stream(chave, p["foto"], metadata={"familia_id": user.familia_id})
    mural_col().insert_one({
        "chave": chave, "familia_id": user.familia_id, "membro_id": user.id, "nome": moradores(user).get(user.id, "Alguém da família"),
        "desafio": p["desafio"], "texto": p["texto"], "foto": bool(p["foto"]), "carinhos": {}, "em": agora()})
    return {"status": "guardado"}


@router.get("/{chave}/foto")
def foto(chave: str, user: AuthUser = Depends(get_current_user)):
    achado = next(iter(fotos().find({"filename": conferir(chave_valida, chave), "metadata.familia_id": user.familia_id}).limit(1)), None)
    if achado is None:
        raise HTTPException(status_code=404, detail="Foto não encontrada")
    return Response(achado.read(), media_type="image/jpeg", headers={"Cache-Control": "private, max-age=2592000"})


@router.put("/{chave}/carinho")
def carinho(chave: str, payload: dict, user: AuthUser = Depends(get_current_user)):
    frase = payload.get("f")
    if set(payload) != {"f"} or (frase is not None and (isinstance(frase, bool) or not isinstance(frase, int) or not 0 <= frase < regras_casa.CARINHOS)):
        raise HTTPException(status_code=422, detail="Escolha uma frase da lista")
    campo = f"carinhos.{user.id}"
    muda = {"$unset": {campo: ""}} if frase is None else {"$set": {campo: {"f": frase, "nome": moradores(user).get(user.id, "Alguém da família")}}}
    alvo = {"chave": conferir(chave_valida, chave), "familia_id": user.familia_id, "membro_id": {"$ne": user.id}}
    if not mural_col().update_one(alvo, muda).matched_count:
        raise HTTPException(status_code=404, detail="Isto já saiu do mural")
    return {"status": "guardado"}


@router.delete("/{chave}")
def apagar(chave: str, user: AuthUser = Depends(get_current_user)):
    """Só quem pôs pode tirar."""
    tirar({"chave": conferir(chave_valida, chave), "familia_id": user.familia_id, "membro_id": user.id})
    return {"status": "apagado"}
