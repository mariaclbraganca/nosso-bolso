"""Afazeres da pessoa e os que ela divide com a casa. O que é só de uma
pessoa nunca sai para as outras: na soma da casa entra apenas o número."""
from __future__ import annotations

from datetime import date, datetime, timedelta, timezone

from fastapi import APIRouter, Depends, HTTPException
from pymongo import UpdateOne

from auth import AuthUser, get_current_user
from ia_cuidar import afazeres as regras
from ia_cuidar.colecoes import afazeres_col
from ia_cuidar.regras import chave_valida
from ia_cuidar.router_recados import moradores

router = APIRouter(prefix="/afazeres", tags=["cuidar"])


def hoje_aqui() -> date:
    return (datetime.now(timezone.utc) - timedelta(hours=3)).date()


def _conferir(funcao, *args):
    try:
        return funcao(*args)
    except ValueError as erro:
        raise HTTPException(status_code=422, detail=str(erro))


def _achar(user: AuthUser, chave: str) -> dict:
    doc = afazeres_col().find_one({"familia_id": user.familia_id, "chave": _conferir(chave_valida, chave)})
    # Não conta que existe um afazer de outra pessoa.
    if not doc or user.id not in [doc["de"], *doc["quem"], *doc.get("nao", [])]:
        raise HTTPException(status_code=404, detail="Este afazer não está mais na lista")
    return doc


@router.get("")
def ler(user: AuthUser = Depends(get_current_user)):
    hoje, col = hoje_aqui(), afazeres_col()
    desde, casa = regras.janela(hoje), moradores(user)
    meus = {"familia_id": user.familia_id, "quem": user.id}
    lista = col.find({**meus, "$or": [{"st": "a"}, {"st": {"$in": ["f", "l"]}, "em": {"$gte": desde}}]}, {"_id": 0})
    respondi = {**meus, "st": "f", "em": {"$lt": desde}, "$or": [{"de": user.id}, {"ok": user.id}]}
    return {
        "eu": user.id,
        "moradores": [{"id": i, "nome": n} for i, n in casa.items()],
        "itens": [regras.para_o_app(d) for d in lista],
        "dias_antes": sorted(col.distinct("em", respondi)),
        # Só o número do que os outros fizeram neste mês; o app soma os da pessoa.
        "outros_no_mes": col.count_documents({"familia_id": user.familia_id, "st": "f", "em": {"$gte": regras.inicio_do_mes(hoje), "$lte": hoje.isoformat()}, "quem": {"$ne": user.id}}),
    }


@router.put("")
def guardar(payload: dict, user: AuthUser = Depends(get_current_user)):
    """Cria ou corrige um ou vários. Repetir o mesmo envio não duplica."""
    itens, col = _conferir(regras.validar_lista, payload, set(moradores(user)), user.id), afazeres_col()
    antes = {d["chave"]: d for d in col.find({"chave": {"$in": [i["chave"] for i in itens]}})}
    if any(d["familia_id"] != user.familia_id or d["de"] != user.id for d in antes.values()):
        raise HTTPException(status_code=404, detail="Este afazer não está mais na lista")
    col.bulk_write([UpdateOne(
        {"chave": i["chave"]},
        {"$set": {**i, **regras.reeditado(antes.get(i["chave"]), i)},
         "$setOnInsert": {"familia_id": user.familia_id, "de": user.id, "st": "a", "em": "", "criado": datetime.now(timezone.utc)}},
        upsert=True) for i in itens])
    # Apagado há mais de um dia já não tem como desfazer: sai do banco.
    col.delete_many({"familia_id": user.familia_id, "de": user.id, "st": "x", "em": {"$lt": (hoje_aqui() - timedelta(days=1)).isoformat()}})
    return {"status": "guardado", "quantos": len(itens)}


@router.patch("/{chave}")
def mudar(chave: str, payload: dict, user: AuthUser = Depends(get_current_user)):
    doc, muda = _achar(user, chave), _conferir(regras.validar_mudanca, payload, hoje_aqui())
    if not regras.pode_mudar(doc, user.id, muda["st"]):
        raise HTTPException(status_code=403, detail="Só quem criou pode fazer isto")
    if muda["st"] == "x":
        muda["em"] = muda["em"] or hoje_aqui().isoformat()
    afazeres_col().update_one({"_id": doc["_id"]}, {"$set": muda})
    return {"status": "guardado"}


@router.put("/{chave}/resposta")
def responder(chave: str, payload: dict, user: AuthUser = Depends(get_current_user)):
    doc = _achar(user, chave)
    if set(payload) != {"sim"}:
        raise HTTPException(status_code=422, detail="Diga se pode participar")
    afazeres_col().update_one({"_id": doc["_id"]}, {"$set": _conferir(regras.resposta, doc, user.id, payload["sim"])})
    return {"status": "guardado"}
