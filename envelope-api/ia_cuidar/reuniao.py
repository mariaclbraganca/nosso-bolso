"""O relatório de domingo: a comida da casa, o movimento somado e os combinados.

Só soma o que é da casa. Treino de uma pessoa aparece apenas se ela tocar em
mostrar. Humor, saúde e páginas pessoais nunca entram."""
from __future__ import annotations

import re
from datetime import date, timedelta

from ia_cuidar.alimentos_casa import LISTA, achar
from ia_cuidar.despensa import _dia, limpar

NATURAL = {"verde", "fruta"}
# O que sai da fábrica pronto, com muitos ingredientes.
_FABRICA = {"macarrao-instantaneo", "suco", "mistura-para-bolo", "refrigerante", "refresco-em-po", "margarina", "batata-palha", "linguica",
            "almondega", "salsicha", "leite-condensado", "bebida-lactea", "pao-de-queijo", "biscoito", "rosquinha", "achocolatado", "adocante"}
_SIMPLES = {"queijo-mussarela", "manteiga", "iogurte", "creme-de-leite", "pao-frances", "pao-de-forma", "broa", "macarrao", "molho-de-tomate",
            "acucar", "farinha-de-trigo", "amido-de-milho", "fermento", "sal", "oleo", "azeite", "milho-verde"}
_FORA_DA_LISTA = re.compile(r"\bsalgadinho|\bbala\b|\bbombom|\bchocolate|\bgelatina|\btempero pronto|\bnugget|\bpresunto|\bmortadela|\bsorvete|\benergetico")
_FOLHAS = {"alface", "couve", "repolho", "brocolis"}
COMO = {"fez", "parte", "nao"}
MOVIMENTOS = {"forca": "treinos", "yoga": "treinos", "corda": "treinos", "caminhada": "caminhadas", "bicicleta": "bicicleta"}
SEMANAS = 26


def grupo_da_comida(*nomes) -> int | None:
    """0 natural, 1 simples, 2 industrializada; None quando não é comida ou não conhece."""
    if any(_FORA_DA_LISTA.search(limpar(n)) for n in nomes if n):
        return 2
    chave = achar(*nomes)
    if not chave:
        return None
    return 2 if chave in _FABRICA else 1 if chave in _SIMPLES else 0


def comida(compras: list[dict], hoje: date) -> dict:
    """As comidas compradas nesta semana e na anterior, contadas por item do cupom."""
    inicio, antes = hoje - timedelta(days=6), hoje - timedelta(days=13)
    semanas, folhas, estragou = {"agora": [0, 0, 0], "antes": [0, 0, 0]}, False, []
    for compra in compras:
        dia = _dia(compra.get("data_compra"))
        if not dia or not antes <= dia <= hoje:
            continue
        qual = "agora" if dia >= inicio else "antes"
        for item in compra.get("itens") or []:
            nomes = (item.get("nome_padronizado"), item.get("nome_original"))
            g = grupo_da_comida(*nomes)
            if g is None:
                continue
            semanas[qual][g] += 1
            chave = achar(*nomes)
            folhas = folhas or (qual == "agora" and chave in _FOLHAS)
            if item.get("status_consumo") == "estragou" and chave:
                estragou.append(LISTA[chave]["nome"])
    return {**semanas, "folha": folhas, "estragou": sorted(set(estragou))[:6]}


def movimento(dias: list[dict]) -> dict:
    """{treinos, caminhadas, bicicleta}: respirar não conta como movimento."""
    soma = {"treinos": 0, "caminhadas": 0, "bicicleta": 0}
    for d in dias:
        for t in d.get("treinos") or []:
            campo = MOVIMENTOS.get(str((t if isinstance(t, dict) else {}).get("p")))
            if campo:
                soma[campo] += 1
    return soma


def _texto(valor, maximo: int, nome: str, vazio: bool = False) -> str:
    if not isinstance(valor, str) or (not vazio and not valor.strip()):
        raise ValueError(f"Escreva {nome}")
    return " ".join(valor.split())[:maximo]


def validar_combinado(dados: dict, moradores: set[str]) -> dict:
    """{texto, quem: id ou '' (todos juntos), dia: AAAA-MM-DD, como: fez|parte|nao|None}"""
    if set(dados) - {"texto", "quem", "dia", "como"}:
        raise ValueError("Campo desconhecido")
    quem, como = dados.get("quem") or "", dados.get("como")
    if quem and quem not in moradores:
        raise ValueError("Escolha alguém da casa")
    if como is not None and como not in COMO:
        raise ValueError("Resposta inválida")
    dia = _dia(dados.get("dia"))
    if not dia:
        raise ValueError("Escolha o dia")
    return {"texto": _texto(dados.get("texto"), 120, "o combinado"), "quem": quem, "dia": dia.isoformat(), "como": como}


def validar_ajuste(dados: dict) -> dict:
    """{hora: 7 a 21} para todo domingo; {pular: domingo, em: AAAA-MM-DDTHH ou ''} para esta semana."""
    if not dados or set(dados) - {"hora", "pular", "em"}:
        raise ValueError("Campo desconhecido")
    saida = {}
    if "hora" in dados:
        hora = dados["hora"]
        if isinstance(hora, bool) or not isinstance(hora, int) or not 7 <= hora <= 21:
            raise ValueError("A reunião fica entre 7h e 21h")
        saida["hora"] = hora
    if "pular" in dados:
        dia, em = _dia(dados["pular"]), dados.get("em") or ""
        if not dia or (em and not re.fullmatch(r"\d{4}-\d{2}-\d{2}T\d{2}", str(em))):
            raise ValueError("Data inválida")
        saida["mudou"] = {"domingo": dia.isoformat(), "em": em}
    return saida


def validar_semana(dados: dict) -> dict:
    """O retrato do domingo. É só para olhar depois: nenhum saldo sai daqui."""
    if set(dados) - {"gasto", "fecha", "combinado"}:
        raise ValueError("Campo desconhecido")
    saida = {}
    for campo in ("gasto", "fecha", "combinado"):
        v = dados.get(campo)
        if isinstance(v, bool) or not isinstance(v, (int, float)) or not 0 <= v < 10_000_000:
            raise ValueError("Valor inválido")
        saida[campo] = round(float(v), 2)
    return saida


def so_recentes(semanas: dict) -> dict:
    return {k: semanas[k] for k in sorted(semanas)[-SEMANAS:]}


def combinados_visiveis(guardados: dict, hoje: date) -> list[dict]:
    """Os das duas últimas semanas, na ordem do dia."""
    corte = (hoje - timedelta(days=14)).isoformat()
    return sorted(({"chave": k, **c} for k, c in guardados.items() if c.get("dia", "") >= corte or c.get("em", "") >= corte),
                  key=lambda c: (c.get("dia", ""), c["chave"]))
