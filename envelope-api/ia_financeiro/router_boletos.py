"""Rotas dos avisos de boleto e do que a tela Planejar guarda no MongoDB."""
from datetime import datetime
from typing import Literal, Optional

from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel, Field

from auth import AuthUser, assert_mesma_familia, get_current_user
from database import get_supabase
from ia_compras.mongo_client import get_sync_db
from ia_financeiro.boletos_avisos import aprender, avisos_col, receber
from ia_financeiro.boletos_contas import aplicar_boleto, contas_em_volta, criar, dar_baixa
from ia_financeiro.boletos_regras import eh_aviso_de_fatura
from ia_financeiro.contas_detalhe import detalhes

router_boletos = APIRouter()

_DIA = r"^\d{4}-\d{2}-\d{2}$"


class Aviso(BaseModel):
    tipo: Literal["novo", "pago"]
    emissor: str = Field(min_length=2, max_length=160)
    valor: float = Field(gt=0)
    data: str = Field(pattern=_DIA)  # dia em que o Nubank avisou
    familia_id: Optional[str] = None


class Resposta(BaseModel):
    """conta_id = conta que já existe; sem ele, cria uma com este nome."""
    conta_id: Optional[str] = None
    nome: Optional[str] = Field(default=None, min_length=1, max_length=80)
    valor: float = Field(gt=0)
    data: str = Field(pattern=_DIA)  # vencimento (boleto novo) ou dia do pagamento
    lembrar: bool = True


def _quem(user: AuthUser) -> str:
    u = get_supabase().table("usuarios").select("nome").eq("id", str(user.id)).execute().data
    return (u[0]["nome"] if u else "").split(" ")[0]


@router_boletos.post("/avisos")
def receber_aviso(payload: Aviso, user: AuthUser = Depends(get_current_user)):
    fam = assert_mesma_familia(user, payload.familia_id)
    return receber(fam, str(user.id), _quem(user), payload.tipo, payload.emissor, payload.valor, payload.data)


def _reservar(aviso_id: str, fam: str) -> dict:
    """Só uma pessoa resolve cada aviso, mesmo com dois celulares ao mesmo tempo."""
    a = avisos_col().find_one_and_update({"_id": aviso_id, "familia_id": fam, "status": "pendente"},
                                         {"$set": {"status": "resolvendo"}})
    if not a:
        raise HTTPException(409, "Este aviso já foi resolvido.")
    return a


@router_boletos.post("/avisos/{aviso_id}/resolver")
def resolver(aviso_id: str, payload: Resposta, user: AuthUser = Depends(get_current_user)):
    aviso = _reservar(aviso_id, user.familia_id)
    try:
        conta = _aplicar(aviso, payload, user)
    except Exception:
        avisos_col().update_one({"_id": aviso_id}, {"$set": {"status": "pendente"}})
        raise
    if payload.lembrar and not eh_aviso_de_fatura(aviso):  # cada pessoa tem o seu cartão
        aprender(user.familia_id, aviso["emissor"], conta["nome"])
    avisos_col().update_one({"_id": aviso_id}, {"$set": {"status": "aplicado", "conta": conta["nome"]}})
    return {"status": "aplicado", "conta": conta["nome"], "mes": conta["mes"]}


def _aplicar(aviso: dict, p: Resposta, user: AuthUser) -> dict:
    fam, mes, novo = user.familia_id, p.data[:7], aviso["tipo"] == "novo"
    aviso = {**aviso, "valor": round(p.valor, 2)}
    contas = contas_em_volta(fam, mes, eh_aviso_de_fatura(aviso))
    if p.conta_id:
        conta = next((c for c in contas if c["id"] == p.conta_id), None)
        if not conta:
            raise HTTPException(404, "Conta não encontrada perto desta data")
        if novo and conta["mes"] != mes:  # a data escolhida é de outro mês
            conta = next((c for c in contas if c["nome"] == conta["nome"] and c["mes"] == mes), None) \
                or criar(fam, conta["nome"], aviso["valor"], p.data)
        if conta["pago"]:
            raise HTTPException(409, f"{conta['nome']} já está paga. Nada mudou.")
    elif p.nome and p.nome.strip():
        nome = p.nome.strip()
        if any(c["nome"].lower() == nome.lower() and c["mes"] == mes for c in contas):
            raise HTTPException(409, f"Já existe a conta {nome} neste mês. Escolha ela na lista.")
        conta = criar(fam, nome, aviso["valor"], p.data)
    else:
        raise HTTPException(422, "Escolha a conta ou dê um nome")
    if novo:
        aplicar_boleto(fam, conta, aviso, p.data)
    elif not dar_baixa(fam, conta, aviso["valor"], str(user.id), p.data, aviso["quem"]):
        raise HTTPException(409, f"{conta['nome']} já está paga. Nada mudou.")
    return conta


@router_boletos.post("/avisos/{aviso_id}/descartar")
def descartar(aviso_id: str, voltar: bool = False, user: AuthUser = Depends(get_current_user)):
    de, para = ("descartado", "pendente") if voltar else ("pendente", "descartado")
    r = avisos_col().update_one({"_id": aviso_id, "familia_id": user.familia_id, "status": de}, {"$set": {"status": para}})
    if not r.matched_count:
        raise HTTPException(404, "Aviso não encontrado")
    return {"status": para}


@router_boletos.get("/estado")
def estado(mes: str, familia_id: str = None, user: AuthUser = Depends(get_current_user)):
    """O que o Planejar mostra além das contas: avisos esperando resposta, o
    planejado ao lado do boleto e se o plano do mês já foi salvo."""
    fam = assert_mesma_familia(user, familia_id)
    contas = contas_em_volta(fam, mes)
    pendentes = [{"id": a["_id"], **{k: a.get(k) for k in (
        "tipo", "emissor", "valor", "dia", "quem", "motivo", "sugestao", "conta_id", "vencimento")}}
        for a in avisos_col().find({"familia_id": fam, "status": "pendente"}).sort("dia", 1)]
    salvo = get_sync_db()["planos_salvos"].find_one({"_id": f"{fam}|{mes}"})
    return [{"salvo": bool(salvo), "pendentes": pendentes,
             "contas": detalhes(fam, [c["id"] for c in contas if c["mes"] == mes])}]


@router_boletos.post("/plano-salvo/{mes}")
def salvar_plano(mes: str, user: AuthUser = Depends(get_current_user)):
    get_sync_db()["planos_salvos"].update_one(
        {"_id": f"{user.familia_id}|{mes}"},
        {"$set": {"familia_id": user.familia_id, "mes": mes, "por": str(user.id), "em": datetime.now()}}, upsert=True)
    return {"ok": True}
