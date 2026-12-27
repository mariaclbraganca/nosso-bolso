"""A despensa com os alimentos da própria família: tem, acabou, comprei e quanto dura."""
from __future__ import annotations

from fastapi import APIRouter, Depends, HTTPException

from auth import AuthUser, get_current_user
from ia_cuidar.alimentos_casa import GRUPOS, LISTA, chave_de
from ia_cuidar.colecoes import casa_col
from ia_cuidar.despensa import ITENS
from ia_cuidar.router_casa import _hoje

router = APIRouter(prefix="/casa", tags=["cuidar"])
CAMPOS = {"tem", "quanto", "por_dia", "nome", "grupo", "fora", "levar"}
GUARDA = 12


def aplicar(antes: dict, pedido: dict, hoje: str) -> dict:
    """O registro novo do alimento. Desfazer no mesmo dia apaga o que tinha entrado."""
    novo = {**antes, **{k: v for k, v in pedido.items() if k in ("nome", "grupo", "por_dia", "fora") and v is not None}}
    if pedido.get("por_dia") == 0:
        novo.pop("por_dia", None)
    # "levar" põe na lista do mercado sem dizer que acabou; qualquer resposta sobre ter em casa tira.
    novo.pop("levar", None) if "levar" in pedido or "tem" in pedido else None
    if pedido.get("levar"):
        novo["levar"] = hoje
    if "tem" not in pedido:
        return novo
    tem, fins, entradas = pedido["tem"], list(antes.get("fins") or []), list(antes.get("entradas") or [])
    novo.pop("fora", None) if not pedido.get("fora") else None
    if tem is True:
        fins = [f for f in fins if f != hoje]
        if pedido.get("quanto"):
            entradas = [e for e in entradas if e["em"] != hoje] + [{"em": hoje, "quanto": pedido["quanto"]}]
    elif tem is False:
        entrou = [e for e in entradas if e["em"] == hoje]
        entradas = [e for e in entradas if e["em"] != hoje]
        if not entrou and hoje not in fins:
            fins.append(hoje)
    return {**novo, "tem": tem, "em": hoje, "fins": fins[-GUARDA:], "entradas": entradas[-GUARDA:]}


def conferir(pedido: dict) -> dict:
    if not isinstance(pedido, dict) or not pedido or len(pedido) > 120:
        raise ValueError("Nada para guardar")
    for chave, p in pedido.items():
        if not isinstance(p, dict) or not p or set(p) - CAMPOS or chave_de(chave) != chave:
            raise ValueError("Alimento inválido")
        if "tem" in p and p["tem"] not in (True, False, None):
            raise ValueError("Diga se tem ou se acabou")
        if not isinstance(p.get("levar", False), bool):
            raise ValueError("Diga se vai para a lista")
        if any(k in p and (isinstance(p[k], bool) or not isinstance(p[k], (int, float)) or not 0 <= p[k] <= 1_000_000) for k in ("quanto", "por_dia")):
            raise ValueError("Quantidade inválida")
        if chave not in LISTA:
            if "nome" in p and (chave_de(str(p["nome"])) != chave or len(str(p["nome"])) > 40):
                raise ValueError("Nome inválido")
            if p.get("grupo", "novo") not in GRUPOS:
                raise ValueError("Grupo inválido")
    return pedido


@router.patch("/alimentos")
def marcar(payload: dict, user: AuthUser = Depends(get_current_user)):
    """{batata: {tem: true, quanto: 2000}, cafe: {tem: false}}"""
    try:
        pedido = conferir(payload)
    except ValueError as erro:
        raise HTTPException(status_code=422, detail=str(erro))
    antes = (casa_col().find_one({"familia_id": user.familia_id}, {"alimentos": 1}) or {}).get("alimentos") or {}
    hoje = _hoje().isoformat()
    novo = {f"alimentos.{k}": aplicar(antes.get(k) or {}, p, hoje) for k, p in pedido.items()}
    # quem ainda não atualizou o aplicativo lê a despensa antiga
    novo.update({f"despensa.{k}": {"tem": p["tem"], "em": hoje} for k, p in pedido.items() if k in ITENS and isinstance(p.get("tem"), bool)})
    casa_col().update_one({"familia_id": user.familia_id}, {"$set": novo}, upsert=True)
    return {"status": "guardado"}
