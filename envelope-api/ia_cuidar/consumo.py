"""O que tem em casa e quanto dura, pelos cupons e pelo que a família marcou."""
from __future__ import annotations

from datetime import date, timedelta

from ia_cuidar.alimentos_casa import LISTA, achar, quanto_veio
from ia_cuidar.despensa import FORA, _dia

JUNTA = 5      # compras tão próximas são o mesmo estoque
LONGE = 45     # intervalo maior quer dizer que faltou cupom no meio
MINIMO = 3     # menos que isso não ensina nada


def compras_por_alimento(compras: list[dict]) -> dict[str, list[tuple[date, float | None]]]:
    """{batata: [(dia, gramas)]}, em ordem, somando o que veio no mesmo dia."""
    soma: dict[str, dict[date, float | None]] = {}
    for compra in compras:
        dia = _dia(compra.get("data_compra"))
        if not dia:
            continue
        for item in compra.get("itens") or []:
            nomes = [item.get("nome_original"), item.get("nome_padronizado")]
            chave = achar(*reversed(nomes))
            if not chave or item.get("status_consumo") in FORA:
                continue
            q, dias = quanto_veio(chave, nomes, item.get("quantidade"), item.get("unidade")), soma.setdefault(chave, {})
            antes = dias.get(dia, 0)
            dias[dia] = None if q is None or antes is None else antes + q
    return {k: sorted(v.items()) for k, v in soma.items()}


def _entradas(cupons: list, marcadas: list[dict]) -> list[tuple[date, float | None]]:
    """Junta cupom e "Comprei". A mesma compra contada dos dois jeitos vale uma vez."""
    l = list(cupons)
    for m in marcadas:
        dia = _dia(m.get("em"))
        if dia and all(abs((dia - d).days) > 2 for d, _ in cupons):
            l.append((dia, m.get("quanto")))
    juntas: list[tuple[date, float | None]] = []
    for dia, q in sorted(l, key=lambda x: x[0]):
        if juntas and (dia - juntas[-1][0]).days <= JUNTA:
            d, antes = juntas[-1]
            juntas[-1] = (d, None if q is None or antes is None else antes + q)
        else:
            juntas.append((dia, q))
    return juntas


def ritmo(entradas: list[tuple[date, float | None]], fins: list[date], hoje: date) -> dict | None:
    """O intervalo mais novo que ensina quanto a casa usa por dia. "Acabou" vale mais que a próxima compra."""
    for i in range(len(entradas) - 1, -1, -1):
        dia, q = entradas[i]
        proxima = entradas[i + 1][0] if i + 1 < len(entradas) else None
        fim = next((f for f in fins if f > dia and f <= (proxima or hoje)), None)
        ate = fim or proxima
        if not q or not ate or not MINIMO <= (ate - dia).days <= LONGE:
            continue
        dias = (ate - dia).days
        return {"quanto": round(q, 1), "de": dia.isoformat(), "ate": ate.isoformat(), "dias": dias, "por_dia": round(q / dias, 3), "certo": fim is not None}
    return None


def juntar_marcas(antigas: dict, novas: dict) -> dict:
    """O que foi marcado pelo aplicativo anterior continua valendo, se for mais novo."""
    saida = dict(novas)
    for chave, m in antigas.items():
        if chave in LISTA and isinstance(m, dict) and m.get("em"):
            atual = novas.get(chave) or {}
            if not atual.get("em") or str(m["em"]) > str(atual["em"]):
                saida[chave] = {**atual, "tem": m.get("tem"), "em": m["em"]}
    return saida


def montar(compras: list[dict], marcados: dict, hoje: date) -> dict:
    """Os alimentos que esta família conhece: tem ou não, desde quando e quanto dura."""
    saida, por = {}, compras_por_alimento([c for c in compras if (_dia(c.get("data_compra")) or date.max) <= hoje])
    for chave in [*LISTA, *(k for k in marcados if k not in LISTA)]:
        cupons, marca = por.get(chave, []), marcados.get(chave) or {}
        if not cupons and not marca or marca.get("fora"):
            continue
        a = LISTA.get(chave) or {"nome": marca.get("nome") or chave, "grupo": marca.get("grupo") or "novo", "dias": 30}
        fins = sorted(d for d in map(_dia, marca.get("fins") or []) if d)
        r = ritmo(_entradas(cupons, marca.get("entradas") or []), fins, hoje)
        cupom, em = cupons[-1][0] if cupons else None, _dia(marca.get("em"))
        if em and (not cupom or em >= cupom):
            tem, dia = marca.get("tem"), em
        else:
            tem, dia = True, cupom
        # passou do tempo de guardar: ninguém sabe se ainda tem
        if tem and dia and hoje - dia > timedelta(days=a["dias"]):
            tem = None
        levar = _dia(marca.get("levar"))
        saida[chave] = {"nome": a["nome"], "grupo": a["grupo"], "tem": tem, "em": dia.isoformat() if dia else None,
                        **({"ritmo": r} if r else {}), **({"por_dia": marca["por_dia"]} if marca.get("por_dia") else {}),
                        **({"levar": True} if levar and (not cupom or levar >= cupom) else {})}
    return saida
