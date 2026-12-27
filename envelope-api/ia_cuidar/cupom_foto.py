"""Limpa o que a IA leu na foto do cupom, da sacola ou da geladeira."""
from __future__ import annotations

import re

from ia_cuidar.alimentos_casa import GRUPOS, LISTA, achar, chave_de, quanto_veio

PERGUNTA = f"""Esta foto é de um cupom de mercado, de compras ou de uma geladeira brasileira.
Se houver texto de cupom, leia TODAS as linhas de produto, uma por uma, mesmo abreviadas. Se não houver texto, diga os alimentos que você vê.
Responda só JSON, sem espaços extras: {{"itens":[{{"l":"linha como está no papel","n":"nome simples","c":true,"q":1,"u":"un","g":"verde","s":true}}],"cortado":false}}
n = nome simples do alimento em português; use um destes quando servir: {", ".join(a["nome"] for a in LISTA.values())}. Se não servir nenhum, escreva um nome curto.
c = true se for comida ou bebida; false para limpeza, higiene e outros. q = quantidade. u = kg, l ou un.
g = um de: {", ".join(sorted(GRUPOS - {"novo"}))}. s = false se você não tem certeza do nome.
cortado = true se o papel aparece incompleto. Não invente linhas. Sem nada legível: {{"itens":[],"cortado":false}}."""


# Na Alimentação não aparece dinheiro: o preço do fim da linha sai.
_PRECO = re.compile(r"(?:\s+(?:R\$\s*)?\d+[.,]\d{2}(?!\d)\s*[A-Z]?)+\s*$")


def limpar_cupom(lido: dict) -> dict:
    """{itens: [{linha, chave, nome, grupo, quanto, novo, certo}], fora: [nomes], cortado}"""
    itens, fora, vistos = [], [], {}
    for x in (lido.get("itens") if isinstance(lido.get("itens"), list) else [])[:150]:
        if not isinstance(x, dict):
            continue
        linha, nome = _PRECO.sub("", str(x.get("l") or "").strip())[:60], str(x.get("n") or "").strip()[:40]
        if not nome and not linha:
            continue
        if x.get("c") is False:
            fora.append(nome or linha)
            continue
        chave = achar(nome, linha) or chave_de(nome)
        if not chave:
            continue
        a = LISTA.get(chave)
        quanto = quanto_veio(chave, [linha, nome], x.get("q"), x.get("u")) if a else None
        if chave in vistos:  # o mesmo alimento em duas linhas é um só
            v = vistos[chave]
            v["quanto"] = v["quanto"] + quanto if quanto and v["quanto"] else None
            continue
        vistos[chave] = {"linha": linha, "chave": chave, "nome": a["nome"] if a else nome[:1].upper() + nome[1:],
                         "grupo": a["grupo"] if a else x.get("g") if x.get("g") in GRUPOS else "novo",
                         "quanto": quanto, "novo": a is None, "certo": x.get("s") is not False}
        itens.append(vistos[chave])
    return {"itens": itens, "fora": fora[:40], "cortado": lido.get("cortado") is True}
