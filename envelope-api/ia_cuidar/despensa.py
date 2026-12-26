"""O que tem em casa, juntando os cupons do mercado com o que a família marcou."""
from __future__ import annotations

import re
import unicodedata
from datetime import date, datetime, timedelta

# palavras do cupom · dias até perguntar "ainda tem?"
ITENS = {
    "ovos": (r"\bovos?\b", 21),
    "frango": (r"\bfrango|\bcoxa|\bsobrecoxa|\bpeito de fr", 10),
    "feijao": (r"\bfeijao|\bfeij\b|\blentilha|\bgrao de bico", 45),
    "arroz": (r"\barroz\b", 45),
    "legumes": (r"\blegume|\bcenoura|\bbrocoli|\babobor|\babobrinha|\bchuchu|\bbeterraba|\bvagem|\bquiabo|\btomate"
                r"|\balface|\bcouve|\brucula|\brepolho|\bpepino|\bberinjela", 7),
    "iogurte": (r"\biogurte|\biog\b|\bcoalhada", 14),
    "fruta": (r"\bfruta|\bbanana|\bmaca\b|\bmamao|\blaranja|\bmanga\b|\buva\b|\bmelancia|\babacaxi|\bmorango|\bpera\b"
              r"|\babacate|\bmelao|\btangerina|\bmexerica|\bgoiaba", 7),
    "aveia": (r"\baveia|\bgranola", 60),
}
# o nome do alimento num produto que não é o alimento
NAO_E = re.compile(r"\bsuco|\brefri|\brefrigerante|\bnectar|\bbiscoito|\bbolacha|\bbala\b|\bchocolate|\bmolho|\bextrato|\bcaldo"
                   r"|\bshampoo|\bsabonete|\bracao|\bdetergente|\bfarinha|\bmacarrao|\btempero|\bdoce\b|\bgelatina|\bpascoa")
FORA = {"acabou", "estragou", "consumido"}


def limpar(texto: str) -> str:
    sem = unicodedata.normalize("NFD", str(texto or "").lower())
    return "".join(c for c in sem if unicodedata.category(c) != "Mn")


def reconhecer(nome: str) -> str | None:
    nome = limpar(nome)
    if NAO_E.search(nome):
        return None
    return next((k for k, (palavras, _) in ITENS.items() if re.search(palavras, nome)), None)


def _dia(valor) -> date | None:
    if isinstance(valor, datetime):
        return valor.date()
    try:
        return date.fromisoformat(str(valor)[:10])
    except ValueError:
        return None


def montar(compras: list[dict], marcados: dict, hoje: date) -> dict:
    """{ovos: {tem: True|False|None, em, origem, duvida}}. Vale o registro mais novo."""
    ultima: dict[str, date] = {}
    for compra in compras:
        dia = _dia(compra.get("data_compra"))
        if not dia or dia > hoje:
            continue
        for item in compra.get("itens") or []:
            chave = None if item.get("status_consumo") in FORA else reconhecer(item.get("nome_padronizado") or item.get("nome_original"))
            if chave and dia > ultima.get(chave, date.min):
                ultima[chave] = dia
    saida = {}
    for chave, (_, validade) in ITENS.items():
        cupom, marca = ultima.get(chave), marcados.get(chave) or {}
        em = _dia(marca.get("em"))
        # no mesmo dia, o que a pessoa marcou vale mais que o cupom
        if em and (not cupom or em >= cupom):
            tem, origem, dia = bool(marca.get("tem")), "marcado", em
        elif cupom:
            tem, origem, dia = True, "cupom", cupom
        else:
            saida[chave] = {"tem": None, "em": None, "origem": None, "duvida": False}
            continue
        saida[chave] = {"tem": tem, "em": dia.isoformat(), "origem": origem,
                        "duvida": tem and hoje - dia > timedelta(days=validade)}
    return saida
