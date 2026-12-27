"""Quanto a casa costuma pagar por quilo, litro ou unidade, pelos cupons lidos."""
from __future__ import annotations

from datetime import date

from ia_cuidar.alimentos_casa import LISTA, achar, quanto_veio
from ia_cuidar.despensa import _dia

MESES = 3          # quantos meses anteriores aparecem no gráfico
ESTRANHO = 3       # preço três vezes maior ou menor é outra embalagem, não economia
MEDIDA = {"g": ("kg", 1000), "ml": ("litro", 1000), "un": ("unidade", 1)}


def _valor(item: dict) -> float:
    total = item.get("valor_total_item") or (item.get("valor_unitario") or 0) * (item.get("quantidade") or 0)
    return float(total) if isinstance(total, (int, float)) and total > 0 else 0.0


def por_mes(compras: list[dict]) -> dict[str, dict[str, list[float]]]:
    """{cafe: {'2026-11': [reais, quantidade]}}; sem quantidade conhecida, o item não entra."""
    saida: dict[str, dict[str, list[float]]] = {}
    for compra in compras:
        dia = _dia(compra.get("data_compra"))
        for item in (compra.get("itens") or []) if dia else []:
            nomes, valor = [item.get("nome_original"), item.get("nome_padronizado")], _valor(item)
            chave = achar(*reversed(nomes)) if valor else None
            q = quanto_veio(chave, nomes, item.get("quantidade"), item.get("unidade")) if chave else None
            if not q:
                continue
            soma = saida.setdefault(chave, {}).setdefault(dia.isoformat()[:7], [0.0, 0.0])
            soma[0] += valor
            soma[1] += q / MEDIDA[LISTA[chave]["base"]][1]
    return saida


def montar(compras: list[dict], hoje: date) -> dict:
    """Produtos com o preço dos meses anteriores e o que saiu mais barato ou mais caro neste mês."""
    mes, produtos, trocas = hoje.isoformat()[:7], [], []
    for chave, meses in por_mes(compras).items():
        a, antes = LISTA[chave], {m: v for m, v in meses.items() if m < mes}
        ultimos = sorted(antes)[-MESES:]
        if not ultimos and mes not in meses:
            continue
        historico = [{"mes": m, "preco": round(antes[m][0] / antes[m][1], 2)} for m in ultimos]
        agora = meses.get(mes)
        if not historico and agora:
            historico = [{"mes": mes, "preco": round(agora[0] / agora[1], 2)}]
        produtos.append({"chave": chave, "nome": a["nome"], "medida": MEDIDA[a["base"]][0], "historico": historico,
                         "vezes": len(meses)})
        if agora and ultimos:
            costume = sum(antes[m][0] for m in ultimos) / sum(antes[m][1] for m in ultimos)
            normal = costume * agora[1]
            if normal / ESTRANHO < agora[0] < normal * ESTRANHO:
                trocas.append({"nome": a["nome"], "pagou": round(agora[0], 2), "costume": round(normal, 2)})
    produtos.sort(key=lambda p: (-p["vezes"], p["nome"]))
    trocas.sort(key=lambda t: -abs(t["costume"] - t["pagou"]))
    return {"produtos": produtos, "mes": trocas, "economia": round(sum(t["costume"] - t["pagou"] for t in trocas), 2)}
