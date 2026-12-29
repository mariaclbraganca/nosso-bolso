"""Regras do módulo Cuidar que não dependem de banco nem de IA."""
from __future__ import annotations

import json
import re
from datetime import date, datetime

from ia_cuidar import comida_propria

SECOES_PERFIL = {"entrevista", "anamnese", "jejum", "alimentacao", "exercicios", "ligacoes", "avisos", "plano",
                 "ajudas", "mente", "lazer", "extra", "rotina"}
CAMPOS_DIA = {
    "agua_ml", "descanso", "refeicoes", "chegada", "depois", "treinos", "respiracao", "acabou", "convite",
    "seu_dia", "mente", "extra", "guia",
}
# Gramas da parte que se come, iguais às do app (frutas.dart).
FRUTAS = {
    "maca": 130, "laranja": 180, "mamao": 155, "manga": 70, "uva": 6, "melancia": 205, "melao": 120, "abacaxi": 75,
    "morango": 12, "pera": 130, "abacate": 400, "goiaba": 130, "tangerina": 135, "ameixa": 60, "pessego": 110,
    "nectarina": 120, "kiwi": 75, "maracuja": 50, "caqui": 110, "figo": 50, "acerola": 8, "jabuticaba": 5, "cereja": 7,
    "mirtilo": 15, "lichia": 10, "pitaya": 200, "carambola": 100, "jaca": 25, "coco": 20, "ameixaseca": 8, "passa": 10,
}
# Gramas de uma medida caseira, iguais aos do app (alimentos_tabela.dart).
ALIMENTOS = {
    "arroz": 25, "feijao": 100, "macarrao": 110, "pao": 50, "batata": 35, "aveia": 15, "farofa": 15, "salada": 50, "legumes": 25,
    "sopa": 130, "banana": 90, "fruta": 140, "frango": 100, "carne": 100, "peixe": 120, "ovos": 50, "queijo": 20, "iogurte": 170,
    "leite": 150, "azeite": 5, "cafe": 50, "doce": 60, "suco": 240, "pizza": 110, **FRUTAS,
}
CAMPOS_RECEITA = {"nome", "ingredientes", "modo", "momentos", "serve", "minutos", "nota", "por", "feita"}
GRAMAS_MAXIMO, TAMANHO_MAXIMO, DIAS_MAXIMO = 2000, 60_000, 120
HORAS_MINIMO, HORAS_MAXIMO = 10, 18


def data_valida(texto: str) -> str:
    """Devolve a data em AAAA-MM-DD ou levanta ValueError."""
    if not re.fullmatch(r"\d{4}-\d{2}-\d{2}", texto or ""):
        raise ValueError("Data inválida: use AAAA-MM-DD")
    return date.fromisoformat(texto).isoformat()


def instante(texto) -> datetime:
    """Lê o horário do app ou do banco, que corta os zeros da fração (…37.84081+00:00)."""
    texto = str(texto).replace("Z", "+00:00")
    return datetime.fromisoformat(re.sub(r"\.(\d+)", lambda m: "." + m[1][:6].ljust(6, "0"), texto))


def periodo(de: str, ate: str) -> tuple[str, str]:
    de, ate = data_valida(de), data_valida(ate)
    dias = (date.fromisoformat(ate) - date.fromisoformat(de)).days
    if dias < 0:
        raise ValueError("O começo precisa ser antes do fim")
    if dias > DIAS_MAXIMO:
        raise ValueError(f"Peça no máximo {DIAS_MAXIMO} dias por vez")
    return de, ate


def _tamanho(dados) -> None:
    if len(json.dumps(dados, default=str, ensure_ascii=False)) > TAMANHO_MAXIMO:
        raise ValueError("Conteúdo grande demais")


def _chaves_seguras(dados) -> None:
    """O Mongo trata '$' e '.' nas chaves como comando ou caminho."""
    if isinstance(dados, dict):
        for chave, valor in dados.items():
            if not isinstance(chave, str) or chave.startswith("$") or "." in chave or "\0" in chave:
                raise ValueError("Nome de campo inválido")
            _chaves_seguras(valor)
    elif isinstance(dados, list):
        for valor in dados:
            _chaves_seguras(valor)


def so_permitidos(dados: dict, permitidos: set[str]) -> dict:
    estranhos = set(dados) - permitidos
    if estranhos:
        raise ValueError(f"Campo desconhecido: {', '.join(sorted(map(str, estranhos)))}")
    if not dados:
        raise ValueError("Nada para guardar")
    _chaves_seguras(dados)
    _tamanho(dados)
    return dados


def validar_dia(dados: dict) -> dict:
    so_permitidos(dados, CAMPOS_DIA)
    agua = dados.get("agua_ml")
    if agua is not None and (isinstance(agua, bool) or not isinstance(agua, (int, float)) or not 0 <= agua <= 8000):
        raise ValueError("Água precisa ficar entre 0 e 8000 ml")
    for campo in ("refeicoes", "treinos", "acabou"):
        if campo in dados and not isinstance(dados[campo], list):
            raise ValueError(f"{campo} precisa ser uma lista")
    return dados


def validar_exame(dados: dict) -> dict:
    """{data, itens: {marcador: {valor, unidade, de, ate}}}. Nome, documento e imagem não entram."""
    so_permitidos(dados, {"data", "itens"})
    data = data_valida(dados.get("data", ""))
    if data > date.today().isoformat():
        raise ValueError("A data do exame não pode ser futura")
    itens = dados.get("itens")
    if not isinstance(itens, dict) or not itens or len(itens) > 60:
        raise ValueError("Informe os resultados do exame")
    limpos = {}
    for marcador, item in itens.items():
        if not re.fullmatch(r"[a-z0-9_]{2,20}", marcador) or not isinstance(item, dict):
            raise ValueError("Resultado inválido")
        numero = {}
        for campo in ("valor", "de", "ate"):
            v = item.get(campo)
            if v is None and campo != "valor":
                continue
            if isinstance(v, bool) or not isinstance(v, (int, float)) or not 0 <= v < 1_000_000:
                raise ValueError(f"Confira o resultado de {marcador}")
            numero[campo] = v
        limpos[marcador] = {**numero, "unidade": str(item.get("unidade") or "")[:20]}
    return {"data": data, "itens": limpos}


def validar_receita(dados: dict) -> dict:
    so_permitidos(dados, CAMPOS_RECEITA)
    if not str(dados.get("nome") or "").strip():
        raise ValueError("Dê um nome para a receita")
    if not str(dados.get("ingredientes") or "").strip():
        raise ValueError("Escreva pelo menos um ingrediente")
    return dados


def meta_jejum(horas) -> float | None:
    """Meta do jejum. O app para em 18 horas de propósito."""
    if horas is None:
        return None
    try:
        horas = float(horas)
    except (TypeError, ValueError):
        raise ValueError("Horas de jejum inválidas")
    if not HORAS_MINIMO <= horas <= HORAS_MAXIMO:
        raise ValueError(f"O jejum fica entre {HORAS_MINIMO} e {HORAS_MAXIMO} horas")
    return horas


def chave_valida(chave) -> str:
    if not isinstance(chave, str) or not re.fullmatch(r"[A-Za-z0-9-]{8,40}", chave):
        raise ValueError("Identificação inválida")
    return chave


def _quantidade(valor) -> float | None:
    if isinstance(valor, bool) or not isinstance(valor, (int, float)) or not valor > 0:
        return None
    return min(12.0, max(0.5, round(valor * 2) / 2))


def _gramas(valor) -> int | None:
    if isinstance(valor, bool) or not isinstance(valor, (int, float)) or not 0 < valor <= GRAMAS_MAXIMO:
        return None
    return max(1, round(valor))


def validar_refeicao(dados) -> dict:
    """{q: qual refeição, t: nome, h: hora, i: {alimento: medidas}, g: {alimento: gramas}}"""
    if not isinstance(dados, dict) or not isinstance(dados.get("i"), dict):
        raise ValueError("Refeição inválida")
    proprios = comida_propria.limpar(dados.get("x"), ALIMENTOS)
    itens = {k: _quantidade(v) for k, v in dados["i"].items() if k in ALIMENTOS or k in proprios}
    if not itens or None in itens.values():
        raise ValueError("Confira os alimentos")
    pesos = {k: _gramas(v) for k, v in (dados.get("g") or {}).items() if k in itens} if isinstance(dados.get("g"), dict) else {}
    if None in pesos.values():
        raise ValueError("Confira o peso dos alimentos")
    return {"q": str(dados.get("q") or "")[:30], "t": str(dados.get("t") or "")[:120], "h": str(dados.get("h") or "")[:5], "i": itens, **({"g": pesos} if pesos else {}), **({"x": proprios} if proprios else {})}


def limpar_prato(lido: dict) -> dict:
    """Só alimentos que o app conhece; o resto vai como texto para a pessoa ver."""
    itens = lido.get("itens") if isinstance(lido.get("itens"), dict) else {}
    outros = lido.get("outros") if isinstance(lido.get("outros"), list) else []
    gramas = {k: g for k, v in itens.items() if k in ALIMENTOS and (g := _gramas(v))}
    # "itens" em medidas é o que o aplicativo anterior sabe ler.
    # Ele também não conhece o nome das frutas: para ele, todas são "fruta".
    antigos: dict[str, float] = {}
    for k, g in gramas.items():
        nome = "fruta" if k in FRUTAS else k
        antigos[nome] = antigos.get(nome, 0) + g / ALIMENTOS[nome]
    return {"itens": {k: _quantidade(v) for k, v in antigos.items()}, "gramas": gramas, "outros": [str(o)[:40] for o in outros[:5] if o]}


def limpar_receita(lido: dict) -> dict:
    def linhas(campo: str) -> str:
        valor = lido.get(campo)
        valor = valor if isinstance(valor, list) else str(valor or "").split("\n")
        return "\n".join(str(v).strip() for v in valor[:60] if v and str(v).strip())[:6000]

    def numero(campo: str, maximo: int) -> int | None:
        v = lido.get(campo)
        return int(v) if isinstance(v, (int, float)) and not isinstance(v, bool) and 1 <= v <= maximo else None

    return {"nome": str(lido.get("nome") or "").strip()[:60], "ingredientes": linhas("ingredientes"), "modo": linhas("modo"),
            "minutos": numero("minutos", 600), "serve": numero("serve", 12)}
