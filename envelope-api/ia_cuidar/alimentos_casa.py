"""Os alimentos da despensa: nome simples, grupo, medida e como aparecem no cupom."""
from __future__ import annotations

import re

from ia_cuidar.despensa import limpar

# nome | grupo | medida (g, ml ou un) | dias que costuma durar guardado | palavras do cupom, sem acento
# A ordem importa: o nome mais específico vem antes.
_TABELA = r"""
Macarrão instantâneo|padaria|un|180|(mac|macarrao|massa)\b.*inst\w*|miojo
Suco|bebida|ml|60|suco|nectar
Mistura para bolo|padaria|un|180|mist\w*.*bolo
Refrigerante|bebida|ml|120|refrigerante|refri
Refresco em pó|bebida|un|180|refresco|ref\b.*po
Margarina|leite|g|90|margarina
Batata-doce|verde|g|20|batata.?doce
Batata palha|padaria|g|90|batat\w* ?palh
Batata|verde|g|25|batata(?! frita)
Cebola|verde|g|35|cebola
Alho|verde|g|60|alho
Cenoura|verde|g|20|cenoura
Molho de tomate|tempero|g|180|(molho|extrato|ext|polpa)\b.*(tomate|tom\b|trad)|molho fugini
Tomate|verde|g|10|tomate
Alface|verde|un|7|alface
Repolho|verde|un|20|repolho
Chuchu|verde|g|14|chuchu
Beterraba|verde|g|20|beterraba
Brócolis|verde|un|7|brocolis
Couve-flor|verde|un|10|couve.?flor
Couve|verde|un|7|couve
Pepino|verde|g|10|pepino
Abobrinha|verde|g|10|abobrinha
Abóbora|verde|g|14|abobora|cabotia
Vagem|verde|g|10|vagem
Inhame|verde|g|20|inhame
Mandioca|verde|g|10|mandioca|aipim|macaxeira
Milho de pipoca|graos|g|180|(milho|mil)\b.*pipoca|pipoca
Amido de milho|graos|g|180|amido|maizena
Milho verde|verde|un|180|milho
Fruta congelada|fruta|g|120|(fruta|polpa|morango|acai)\w*.*cong
Banana|fruta|g|8|banana
Maçã|fruta|g|25|maca
Manga|fruta|g|8|manga(?! rosa)
Laranja|fruta|g|20|laranja
Limão|fruta|g|25|limao
Goiaba|fruta|g|7|goiaba
Maracujá|fruta|g|14|maracuja
Uva|fruta|g|10|uva
Abacate|fruta|un|8|abacate
Melancia|fruta|un|10|melancia
Mamão|fruta|g|8|mamao
Pêssego|fruta|g|8|pessego
Ameixa|fruta|g|10|ameixa
Abacaxi|fruta|un|10|abacaxi
Ovos|carne|un|30|ovos?
Linguiça|carne|g|60|linguica|ling
Almôndega|carne|g|90|almondega
Salsicha|carne|g|60|salsicha
Frango|carne|g|60|frango|fgo|coxa|sobrecoxa
Peixe|carne|g|60|tilapia|peixe|sardinha|atum|merluza
Carne bovina|carne|g|60|bovin\w|carne|patinho|acem|musculo|alcatra|paleta|maminha|coxao
Leite condensado|leite|un|180|leite cond\w*
Creme de leite|leite|un|180|creme (de )?leite(?!.*c/ ?sal)
Manteiga|leite|g|90|manteiga
Iogurte|leite|un|25|iogurte|iog
Bebida láctea|leite|ml|25|bebida lact\w*
Pão de queijo|padaria|g|90|pao de queijo
Queijo mussarela|leite|g|14|mussarela|mucarela|queijo muss\w*|qjo
Leite|leite|ml|120|leite
Pão francês|padaria|un|2|pao frances
Pão de forma|padaria|un|10|pao\b.*(forma|\bf\b)|pao visconti
Macarrão|padaria|g|180|macarrao|mac safra|espaguete|penne
Biscoito|padaria|un|90|biscoito|bisc|bolacha
Rosquinha|padaria|un|60|rosquinha|rosca
Broa|padaria|un|7|broa
Arroz|graos|g|180|arroz
Feijão|graos|g|180|feijao|feij
Lentilha|graos|g|180|lentilha
Aveia|graos|g|180|aveia
Açúcar|graos|g|180|acucar
Farinha de trigo|graos|g|180|farinha (de )?trigo
Óleo|tempero|ml|180|oleo (de )?(soja|milho|girassol|canola)|oleo comp\w*
Azeite|tempero|ml|180|azeite
Orégano|tempero|g|365|oregano
Páprica|tempero|g|365|paprica
Canela|tempero|g|365|canela
Adoçante|tempero|un|365|adocante
Fermento|tempero|g|365|fermento
Sal|tempero|g|365|sal refinado|sal grosso|sal marinho|sal
Achocolatado|bebida|g|180|achocolatado|nescau|toddy
Café|bebida|g|120|cafe
"""
_FORA = re.compile(r"\bsab\b|\bsabonete|\bsabao|\bshampoo|\bcond(icionador)?\b(?=.*cabelo)|\bracao|\bdetergente|\bamaciante|\bdesinf|\bcreme dental"
                   r"|\bpapel|^chocolate|\bbombom|\bbarra de chocolate|\bpascoa|\bsalgadinho|\bbala\b|\bgelatina|\btempero pronto|\bdesodorante|\besponja|\bhidratante")
GRUPOS = {"verde", "fruta", "carne", "leite", "padaria", "graos", "tempero", "bebida", "novo"}


def chave_de(nome: str) -> str:
    """'Pão de forma' vira 'pao-de-forma': seguro para o banco e igual no app."""
    return re.sub(r"[^a-z0-9]+", "-", limpar(nome)).strip("-")[:40]


LISTA = {}
for _linha in _TABELA.strip().split("\n"):
    _nome, _grupo, _base, _dias, _pal = _linha.split("|", 4)
    LISTA[chave_de(_nome)] = {"nome": _nome, "grupo": _grupo, "base": _base, "dias": int(_dias), "re": re.compile(rf"\b(?:{_pal})(?:s|es)?\b")}


def achar(*nomes) -> str | None:
    """A chave do alimento pelo nome do cupom; None se não é comida ou não conhece."""
    for nome in nomes:
        t = limpar(nome)
        if not t or _FORA.search(t):
            continue
        chave = chave_de(t)
        if chave in LISTA:
            return chave
        for chave, a in LISTA.items():
            if a["re"].search(t):
                return chave
    return None


_PESO = re.compile(r"(\d+(?:[.,]\d+)?)\s*(kg|gr?|gramas?|ml|lt?s?|litros?)\b")
_CONTA = re.compile(r"\bc\s*/?\s*(\d+)\b|(\d+)\s*(?:un\w*|ovos?)\b")


def quanto_veio(chave: str, nomes: list, quantidade, unidade) -> float | None:
    """Quantidade na medida do alimento (g, ml ou unidades); None quando o cupom não diz."""
    base = LISTA.get(chave, {}).get("base", "un")
    try:
        n = float(quantidade)
    except (TypeError, ValueError):
        return None
    if not 0 < n < 1000:
        return None
    uni = limpar(unidade)
    if uni in ("kg", "l", "lt"):
        return n * 1000 if base != "un" else None
    texto = " ".join(limpar(x) for x in nomes if x)
    if base == "un":
        if chave != "ovos":
            return n
        pacote = _CONTA.search(texto)
        if pacote:
            return n * int(pacote[1] or pacote[2])
        if re.search(r"\b(?:dz|duzias?)\b", texto):
            return n * 12
        return n if n >= 6 else None  # "1 ovos" é uma cartela de tamanho desconhecido
    achou = _PESO.search(texto)
    if not achou:
        return n * 1000 if chave == "leite" else None  # caixa de leite sem medida no nome: 1 litro
    peso = float(achou[1].replace(",", "."))
    return n * peso * (1000 if achou[2] in ("kg", "l", "lt", "lts") or achou[2].startswith("litro") else 1)
