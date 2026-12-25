"""
Orçado por mês: o valor planejado de cada envelope em cada mês.

Mês sem linhas em orcamento_mes usa o valor planejado do próprio envelope
(herdado, como era antes). "Montar a partir do mês anterior" copia o orçado
efetivo do mês anterior; depois cada valor pode ser ajustado só naquele mês.
"""
from typing import Optional


def orcado_efetivo(envelopes: list, linhas_mes: list, estimativas: Optional[dict] = None) -> list:
    """Orçado de cada envelope no mês: o gravado no mês ou, sem ele, o do envelope."""
    gravado = {l["envelope_id"]: float(l["valor_planejado"]) for l in linhas_mes}
    return [{
        "envelope_id": e["id"],
        "valor_planejado": gravado[e["id"]] if e["id"] in gravado else float(e.get("valor_planejado") or 0),
        "fonte": "mes" if e["id"] in gravado else "herdado",
        **({"estimativa": estimativas[e["id"]]} if e["id"] in (estimativas or {}) else {}),
    } for e in envelopes]


def montar_a_partir(envelopes: list, linhas_anterior: list, mes: str, familia_id: str) -> list:
    """Linhas do novo mês, copiadas do orçado efetivo do mês anterior."""
    return [{"familia_id": familia_id, "envelope_id": i["envelope_id"], "mes": mes,
             "valor_planejado": i["valor_planejado"]}
            for i in orcado_efetivo(envelopes, linhas_anterior)]


def linhas_da_categoria(orcado: dict, envelope_id: str, valor: float, coberto: float, de: Optional[str]) -> list:
    """Orçado do mês quando uma categoria entra no meio dele. Só a parte coberta
    vira orçado; vinda de outra categoria, sai dela e o total não muda."""
    if coberto > valor + 0.004:
        raise ValueError("A parte coberta não pode passar do valor da categoria")
    linhas = [{"envelope_id": envelope_id, "valor_planejado": round(coberto, 2)}]
    if de is not None:
        if de not in orcado or de == envelope_id:
            raise ValueError("Escolha outra categoria para ceder o valor")
        if coberto > orcado[de] + 0.004:
            raise ValueError("A categoria escolhida não tem esse valor")
        linhas.append({"envelope_id": de, "valor_planejado": round(max(orcado[de] - coberto, 0), 2)})
    return linhas
