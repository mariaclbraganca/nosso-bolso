"""O que é da casa: despensa, convite para confirmar uma refeição feita junto e o
aviso, opcional, do que cada pessoa não pode comer. O motivo nunca aparece."""
from __future__ import annotations

from datetime import date, datetime, timedelta, timezone

from fastapi import APIRouter, Depends, HTTPException

from auth import AuthUser, get_current_user
from database import get_supabase
from ia_compras.mongo_client import get_compras_collection
from ia_cuidar import consumo, despensa, regras
from ia_cuidar.colecoes import casa_col, mesa_col

router = APIRouter(prefix="/casa", tags=["cuidar"])
EVITA = {"leite", "gluten", "ovo", "peixe", "carne"}


def _moradores(user: AuthUser) -> dict[str, str]:
    linhas = get_supabase().table("usuarios").select("id, nome").eq("familia_id", user.familia_id).execute().data or []
    return {str(m["id"]): str(m.get("nome") or "").split(" ")[0] or "Alguém da família" for m in linhas}


def _hoje() -> date:
    return (datetime.now(timezone.utc) - timedelta(hours=3)).date()


@router.get("")
def ler(user: AuthUser = Depends(get_current_user)):
    casa = casa_col().find_one({"familia_id": user.familia_id}) or {}
    hoje = _hoje()
    compras = get_compras_collection().find(
        {"familia_id": user.familia_id, "status_integracao": {"$ne": "cancelado"}},
        {"data_compra": 1, "itens.nome_padronizado": 1, "itens.nome_original": 1, "itens.status_consumo": 1,
         "itens.quantidade": 1, "itens.unidade": 1},
    ).sort("data_compra", -1).limit(120)
    compras = list(compras)
    nomes = _moradores(user)
    mesa = mesa_col().find({"para": user.id, "familia_id": user.familia_id, "data": {"$gte": (hoje - timedelta(days=2)).isoformat()}})
    return {
        "despensa": despensa.montar(compras, casa.get("despensa") or {}, hoje),
        "alimentos": consumo.montar(compras, consumo.juntar_marcas(casa.get("despensa") or {}, casa.get("alimentos") or {}), hoje),
        "mesa": [{"id": str(m["chave"]), "de": nomes.get(m["de"], "Alguém da família"), "data": m["data"], "refeicao": m["refeicao"]} for m in mesa],
        "moradores": [{"id": i, "nome": n} for i, n in nomes.items() if i != user.id],
        "restricoes": [{"nome": nomes[i], "evita": v} for i, v in (casa.get("restricoes") or {}).items() if i in nomes and i != user.id and v],
    }


@router.patch("/despensa")
def marcar(payload: dict, user: AuthUser = Depends(get_current_user)):
    """{ovos: true, arroz: false}"""
    if not payload or any(k not in despensa.ITENS or not isinstance(v, bool) for k, v in payload.items()):
        raise HTTPException(status_code=422, detail="Item da despensa inválido")
    em = _hoje().isoformat()
    casa_col().update_one(
        {"familia_id": user.familia_id},
        {"$set": {f"despensa.{k}": {"tem": v, "em": em} for k, v in payload.items()}}, upsert=True,
    )
    return {"status": "guardado"}


@router.put("/restricao")
def restricao(payload: dict, user: AuthUser = Depends(get_current_user)):
    """A própria pessoa escolhe se a casa vê o que ela não pode comer. Lista vazia apaga."""
    evita = payload.get("evita")
    if not isinstance(evita, list) or any(e not in EVITA for e in evita):
        raise HTTPException(status_code=422, detail="Restrição inválida")
    campo = f"restricoes.{user.id}"
    casa_col().update_one({"familia_id": user.familia_id}, {"$set": {campo: evita}} if evita else {"$unset": {campo: ""}}, upsert=True)
    return {"status": "guardado"}


@router.post("/mesa")
def convidar(payload: dict, user: AuthUser = Depends(get_current_user)):
    """Quem comeu junto recebe a refeição para confirmar e ajustar a própria porção."""
    try:
        dados = regras.so_permitidos(payload, {"chave", "para", "data", "refeicao"})
        dia, refeicao = regras.data_valida(dados.get("data", "")), regras.validar_refeicao(dados.get("refeicao"))
        chave = regras.chave_valida(dados.get("chave"))
    except ValueError as erro:
        raise HTTPException(status_code=422, detail=str(erro))
    para = [p for p in dados.get("para") or [] if isinstance(p, str) and p != user.id and p in _moradores(user)]
    for pessoa in para:
        mesa_col().update_one(
            {"chave": chave, "de": user.id, "para": pessoa},
            {"$set": {"familia_id": user.familia_id, "data": dia, "refeicao": refeicao}}, upsert=True,
        )
    return {"status": "enviado", "para": len(para)}


@router.delete("/mesa/{chave}")
def responder(chave: str, user: AuthUser = Depends(get_current_user)):
    """Confirmada ou dispensada: some só para quem respondeu. Quem convidou não fica sabendo."""
    mesa_col().delete_one({"chave": chave, "para": user.id})
    return {"status": "ok"}
