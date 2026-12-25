"""
Parcelas futuras acompanham a compra: mudou valor, nome, data ou cartão, elas
mudam; a compra saiu (ou deixou de ser no crédito), elas saem; voltou, voltam.
"""
import re
from calendar import monthrange
from datetime import datetime, timezone

from fastapi import HTTPException

from ia_financeiro import parcelas_vinculo as vinculo
from parcelas_cartao import somar_meses

_PARCELA = re.compile(r"\s*·\s*1/\d+$")


def nome_da_compra(descricao: str | None) -> str:
    """'Geladeira · 1/6' → 'Geladeira'."""
    return _PARCELA.sub("", descricao or "").strip() or "Compra parcelada"


def mes_da_fatura(data: str, fechamento: int = 30, vencimento: int = 7) -> str:
    """Mês em que vence a fatura da compra (a do dia do fechamento já vai para a próxima)."""
    mes = data[:7]
    dia_fecha = min(fechamento, monthrange(int(mes[:4]), int(mes[5:7]))[1])
    fecha = mes if int(data[8:10]) < dia_fecha else somar_meses(mes, 1)
    return fecha if vencimento > fechamento else somar_meses(fecha, 1)


def meses_entre(de: str, ate: str) -> int:
    return (int(ate[:4]) - int(de[:4])) * 12 + int(ate[5:7]) - int(de[5:7])


def mudancas_do_compromisso(antes: dict, depois: dict, compromisso: dict, fatura) -> dict:
    """O que muda nas parcelas quando a compra passa de `antes` para `depois`.
    `fatura(transacao)` diz em que mês vence a fatura dela."""
    m = {}
    if round(float(depois["valor"]) - float(antes["valor"]), 2):
        m["valor"] = round(float(depois["valor"]), 2)
    if nome_da_compra(depois.get("descricao")) != nome_da_compra(antes.get("descricao")):
        m["descricao"] = nome_da_compra(depois.get("descricao"))[:80]
    andou = meses_entre(fatura(antes), fatura(depois))
    if andou:
        m["mes_fatura"] = somar_meses(compromisso["mes_fatura"], andou)
    return m


def _credito(t: dict) -> bool:
    return (t.get("forma_pagamento") or "credito") == "credito"


def buscar_vinculo(fam: str, transacao: dict) -> dict | None:
    """Compra parcelada sem conseguir ver as parcelas não pode mudar sozinha."""
    try:
        return vinculo.achar(fam, transacao["id"])
    except Exception as exc:
        if _PARCELA.search(transacao.get("descricao") or ""):
            raise HTTPException(503, "Não consegui abrir as parcelas desta compra. Tente de novo em instantes.") from exc
        return None


def _gravar(db, fam: str, compromisso_id: str, dados: dict) -> list:
    return (db.table("cartao_compromissos").update(dados)
            .eq("id", compromisso_id).eq("familia_id", fam).execute().data)


def sair(db, fam: str, tid: str, elo: dict) -> bool:
    """Tira as parcelas junto com a compra. As que a pessoa já tinha tirado ficam fora."""
    vivo = (db.table("cartao_compromissos").select("id").eq("id", elo["compromisso_id"])
            .eq("familia_id", fam).is_("deleted_at", "null").execute().data)
    if not vivo:
        return False
    vinculo.marcar_saida(fam, tid, True)
    _gravar(db, fam, elo["compromisso_id"], {"deleted_at": datetime.now(timezone.utc).isoformat()})
    return True


def voltar(db, fam: str, tid: str, elo: dict) -> bool:
    if not elo.get("saiu_com_a_compra"):
        return False
    _gravar(db, fam, elo["compromisso_id"], {"deleted_at": None})
    vinculo.marcar_saida(fam, tid, False)
    return True


def compra_editada(db, fam: str, antes: dict, depois: dict, elo: dict) -> str | None:
    """Devolve o que aconteceu com as parcelas: 'mudaram', 'sairam', 'voltaram' ou None."""
    achado = (db.table("cartao_compromissos").select("*").eq("id", elo["compromisso_id"])
              .eq("familia_id", fam).execute().data)
    if not achado:
        return None
    cartoes = db.table("cartoes").select("id, dia_fechamento, dia_vencimento, principal").eq("familia_id", fam).execute().data

    def fatura(t: dict) -> str:
        c = next((x for x in cartoes if x["id"] == t.get("cartao_id")), None) or next((x for x in cartoes if x.get("principal")), {})
        return mes_da_fatura(str(t["data"]), c.get("dia_fechamento") or 30, c.get("dia_vencimento") or 7)

    m = mudancas_do_compromisso(antes, depois, achado[0], fatura)
    if m:
        _gravar(db, fam, elo["compromisso_id"], m)
    if _credito(antes) and not _credito(depois):
        return "sairam" if sair(db, fam, antes["id"], elo) else None
    if not _credito(antes) and _credito(depois):
        return "voltaram" if voltar(db, fam, antes["id"], elo) else None
    return "mudaram" if m and not achado[0].get("deleted_at") else None
