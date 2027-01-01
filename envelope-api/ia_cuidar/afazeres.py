"""Afazeres: o que cada pessoa quer fazer, só dela ou com outros da casa.
Regras puras; quem fala com o banco é o router_afazeres."""
from __future__ import annotations

from datetime import date, timedelta

from ia_cuidar.regras import chave_valida, data_valida

MAXIMO_POR_VEZ = 50
TAMANHO = 80
# a fazer, feito, deixado pra lá, apagado (some de vez depois de um dia)
ESTADOS = {"a", "f", "l", "x"}


def _dia_ou_vazio(valor) -> str:
    return "" if valor in (None, "") else data_valida(valor)


def validar_afazer(dados, moradores: set[str], eu: str) -> dict:
    """{chave, texto, dia ('' = sem data), quem: [ids], imp}"""
    if not isinstance(dados, dict) or set(dados) - {"chave", "texto", "dia", "quem", "imp"}:
        raise ValueError("Campo desconhecido")
    texto, quem = dados.get("texto"), dados.get("quem") or []
    if not isinstance(texto, str) or not texto.strip():
        raise ValueError("Escreva o que precisa ser feito")
    if not isinstance(quem, list) or any(q not in moradores for q in quem):
        raise ValueError("Esta pessoa não é da casa")
    if not isinstance(dados.get("imp", False), bool):
        raise ValueError("Diga se é importante")
    return {"chave": chave_valida(dados.get("chave")), "texto": " ".join(texto.split())[:TAMANHO], "dia": _dia_ou_vazio(dados.get("dia")),
            "quem": list(dict.fromkeys([eu, *quem])), "imp": dados.get("imp", False)}


def validar_lista(payload, moradores: set[str], eu: str) -> list[dict]:
    itens = payload.get("itens") if isinstance(payload, dict) else None
    if not isinstance(itens, list) or not 1 <= len(itens) <= MAXIMO_POR_VEZ:
        raise ValueError(f"Guarde de 1 a {MAXIMO_POR_VEZ} afazeres por vez")
    return [validar_afazer(i, moradores, eu) for i in itens]


def validar_mudanca(payload, hoje: date) -> dict:
    """{st, dia, em, imp}: o estado inteiro, para desfazer ser só mandar o de antes."""
    if not isinstance(payload, dict) or set(payload) != {"st", "dia", "em", "imp"}:
        raise ValueError("Mudança incompleta")
    st, em = payload["st"], _dia_ou_vazio(payload["em"])
    if not isinstance(st, str) or st not in ESTADOS or not isinstance(payload["imp"], bool):
        raise ValueError("Mudança inválida")
    if st == "f" and not em:
        raise ValueError("Diga em que dia foi feito")
    if em > hoje.isoformat():
        raise ValueError("Este dia ainda não chegou")
    return {"st": st, "dia": _dia_ou_vazio(payload["dia"]), "em": em, "imp": payload["imp"]}


def pode_mudar(doc: dict, eu: str, st: str) -> bool:
    """Quem participa dá baixa e adia. Só quem criou desiste, apaga ou traz de volta do apagado."""
    if doc["de"] == eu:
        return True
    return eu in doc["quem"] and eu in doc.get("ok", []) and st in {"a", "f"} and doc.get("st") in {"a", "f"}


def resposta(doc: dict, eu: str, sim) -> dict:
    """Conte comigo (true), desta vez não posso (false) ou ainda não respondi (null)."""
    if doc["de"] == eu or eu not in [*doc["quem"], *doc.get("nao", [])]:
        raise ValueError("Este convite não é seu")
    if sim is not None and not isinstance(sim, bool):
        raise ValueError("Diga se pode participar")
    sem = lambda campo: [i for i in doc.get(campo, []) if i != eu]  # noqa: E731
    return {"quem": sem("quem") + ([] if sim is False else [eu]), "ok": sem("ok") + ([eu] if sim else []), "nao": sem("nao") + ([eu] if sim is False else [])}


def reeditado(antes: dict | None, novo: dict) -> dict:
    """Mudar o texto não apaga a resposta de quem continua na lista."""
    antes = antes or {}
    return {"ok": [i for i in antes.get("ok", []) if i in novo["quem"]], "nao": [i for i in antes.get("nao", []) if i not in novo["quem"]]}


def para_o_app(doc: dict) -> dict:
    return {k: doc.get(k, v) for k, v in {"chave": "", "texto": "", "dia": "", "quem": [], "de": "", "ok": [], "nao": [], "imp": False, "st": "a", "em": ""}.items()}


def inicio_do_mes(hoje: date) -> str:
    return hoje.replace(day=1).isoformat()


def janela(hoje: date) -> str:
    """Os feitos mais antigos que isto voltam só como dias do calendário."""
    return (hoje - timedelta(days=400)).isoformat()
