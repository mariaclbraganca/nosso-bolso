"""O que acaba e a casa repõe, fora a comida: limpeza, higiene e ração. O servidor
junta as compras dos cupons; quanto dura quem calcula é o aplicativo."""
from __future__ import annotations

import re
from datetime import date

from ia_cuidar.alimentos_casa import _CONTA, _PESO, chave_de
from ia_cuidar.despensa import _dia, limpar

# nome | medida (g, ml ou un) | como chamar cada um | palavras do cupom, sem acento. O mais específico vem antes.
_TABELA = r"""
Areia do gato|g|pacote|areia\b.*(gato|higien|sanit)|granulado higien\w*
Ração|g|pacote|racao|pedigree|whiskas|golden (formula|special)|premier pet|petisco\b.*(cao|caes|gato)
Papel higiênico|un|rolo|papel hig\w*|pap hig\w*|ph\b.*(folha|rolo)
Papel toalha|un|rolo|(papel|pap|toalha)\b.*(toalha|papel)
Guardanapo|un|pacote|guardanapo
Creme dental|un|tubo|creme dental|cr\w* dent\w*|pasta (de )?dente\w*|gel dental
Escova de dente|un|escova|(escova|esc)\b.*dent\w*
Fio dental|un|rolo|fio dental
Enxaguante bucal|ml|frasco|enxag\w*.*(bucal|antis)|antis\w* bucal
Sabão em pó|g|caixa|(sabao|detergente|lava roupas?|sab)\b.*\bpo\b
Sabão líquido|ml|galão|(sabao|sab|lava roupas?|detergente)\b.*(liq\w*|roupas?)(?!.*(corpo|intimo|maos))
Sabão em barra|g|barra|sabao\b.*barra|sabao
Sabonete|un|unidade|sabonete|sab\b
Condicionador|ml|frasco|condicionador|cond\b.*\d+ ?ml
Shampoo|ml|frasco|shampoo|xampu|sh\b.*\d+ ?ml
Creme de cabelo|g|pote|creme (de )?(trat\w*|pentear|hidrat\w*)|masc\w* (hidrat\w*|capilar)|mascara de hidrat\w*
Desodorante|un|unidade|desodorante|desod|antitransp\w*
Absorvente|un|pacote|absorvente|abs\b.*(abas|noturno)
Fralda|un|pacote|fralda
Hastes flexíveis|un|caixa|hastes? flex\w*|cotonete
Barbeador|un|unidade|(ap\w*|lamina|carga)\b.*barb\w*|barbeador|prestobarba
Amaciante|ml|frasco|amaciante
Água sanitária|ml|frasco|agua sanit\w*|candida
Desinfetante|ml|frasco|desinf\w*
Detergente|ml|frasco|detergente|deterg|det\b.*(liq|neutro|ml)
Limpador|ml|frasco|limpador|multiuso|limpa vidros?|veja\b
Esponja|un|unidade|esponja|la de aco|palha de aco
Saco de lixo|un|pacote|sacos?\b.*lixo
Filtro de café|un|caixa|filtro\b.*(cafe|papel)|coador
Pilha|un|unidade|pilha
"""
LISTA: dict[str, dict] = {}
for _linha in _TABELA.strip().split("\n"):
    _nome, _base, _um, _pal = _linha.split("|", 3)
    LISTA[chave_de(_nome)] = {"nome": _nome, "base": _base, "um": _um, "re": re.compile(rf"\b(?:{_pal})(?:s|es)?\b")}
_ROLOS = re.compile(r"(\d+)\s*(?:rolos?|rl)\b|\bl(?:eve)?\s*(\d+)\s*p")


def achar(*nomes) -> str | None:
    for t in map(limpar, filter(None, nomes)):
        for chave, a in LISTA.items():
            if a["re"].search(t):
                return chave
    return None


def quanto_veio(chave: str, nomes: list, quantidade) -> float | None:
    """Gramas, ml ou unidades da compra; None quando o cupom não diz."""
    try:
        n = float(quantidade)
    except (TypeError, ValueError):
        return None
    if not 0 < n < 1000:
        return None
    texto = " ".join(limpar(x) for x in nomes if x)
    if LISTA[chave]["base"] != "un":
        achou = _PESO.search(texto)
        return n * float(achou[1].replace(",", ".")) * (1000 if achou[2][0] in "kl" else 1) if achou else None
    if chave in ("papel-higienico", "papel-toalha", "sabonete"):
        pacote = _ROLOS.search(texto) or _CONTA.search(texto)
        if pacote:
            return n * int(pacote[1] or pacote[2])
        return n if chave == "sabonete" else None  # "1 papel higiênico" é um fardo de tamanho desconhecido
    return n


def _valor(item: dict) -> float:
    v = item.get("valor_total_item") or (item.get("valor_unitario") or 0) * (item.get("quantidade") or 0)
    return float(v) if isinstance(v, (int, float)) and v > 0 else 0.0


def montar(compras: list[dict], marcas: dict, hoje: date) -> list[dict]:
    """Cada produto com as compras em ordem (o mesmo dia é uma compra só) e o que a família marcou."""
    por: dict[str, dict[date, list]] = {}
    for compra in compras:
        dia = _dia(compra.get("data_compra"))
        for item in (compra.get("itens") or []) if dia and dia <= hoje else []:
            nomes = [item.get("nome_original"), item.get("nome_padronizado")]
            chave = achar(*nomes)
            if not chave:
                continue
            q, dias = quanto_veio(chave, nomes, item.get("quantidade")), por.setdefault(chave, {})
            antes = dias.get(dia, [0.0, 0.0])
            dias[dia] = [None if q is None or antes[0] is None else antes[0] + q, antes[1] + _valor(item)]
    saida = []
    for chave in [*por, *(k for k in marcas if k not in por)]:
        marca, a = marcas.get(chave) or {}, LISTA.get(chave)
        if marca.get("fora") or not (a or marca.get("nome")):
            continue
        a = a or {"nome": marca["nome"], "base": "un", "um": "unidade"}
        saida.append({"chave": chave, "nome": a["nome"], "base": a["base"], "um": a["um"], "marca": marca,
                      "compras": [{"em": d.isoformat(), "quanto": q, "valor": round(v, 2)} for d, (q, v) in sorted(por.get(chave, {}).items())]})
    return saida


def validar_marca(chave: str, m) -> dict:
    """{nome?, dura?, em?, lista?, fora?, compras?: [dias]}: tudo o que a família pode dizer de um produto."""
    if not re.fullmatch(r"[a-z0-9-]{2,40}", chave or "") or not isinstance(m, dict) or set(m) - {"nome", "dura", "em", "lista", "fora", "compras"}:
        raise ValueError("Produto inválido")
    dura, nome, dias = m.get("dura"), m.get("nome"), m.get("compras") or []
    if dura is not None and (isinstance(dura, bool) or not isinstance(dura, int) or not 0 <= dura <= 1000):
        raise ValueError("Duração inválida")
    if nome is not None and (not isinstance(nome, str) or not 1 < len(nome.strip()) <= 40):
        raise ValueError("Nome inválido")
    if chave not in LISTA and not nome:
        raise ValueError("Falta o nome do produto")
    if any(not isinstance(m.get(k, False), bool) for k in ("lista", "fora")) or not isinstance(dias, list) or len(dias) > 30:
        raise ValueError("Produto inválido")
    for d in [*dias, *([m["em"]] if m.get("em") is not None else [])]:
        try:
            date.fromisoformat(d)
        except (TypeError, ValueError):
            raise ValueError("Data inválida")
    return {k: (v.strip() if k == "nome" else v) for k, v in m.items() if v is not None and v is not False and v != []}
