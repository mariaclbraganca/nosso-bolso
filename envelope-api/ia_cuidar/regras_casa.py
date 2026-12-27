"""O que uma pessoa pode contar para a casa. Só o que ela escolheu mandar:
nada de humor, dor, tempo de treino ou lugar gravado na foto."""
from __future__ import annotations

import base64
import binascii
import re

from ia_cuidar.regras import chave_valida, data_valida

ESTADOS = {"trabalho", "descanso", "ajuda"}
DESAFIOS = {"chegada", "novo", "verde", "junto", "tres", "primeira", "passeio", "corda"}
RECADOS = {"almoco", "cachorros", "ajuda", "desafio", "passeio"}
CARINHOS = 3
FOTO_MAXIMA = 700_000


def validar_estado(dados: dict) -> str:
    estado = dados.get("estado")
    if set(dados) != {"estado"} or (estado != "" and estado not in ESTADOS):
        raise ValueError("Escolha um estado da lista")
    return estado


def validar_recado(dados: dict) -> dict:
    """{tipo, para: [ids] ou nada para a casa toda, dados}. Os textos ficam no app."""
    tipo, para, extra = dados.get("tipo"), dados.get("para"), dados.get("dados") or {}
    if set(dados) - {"tipo", "para", "dados"} or tipo not in RECADOS or not isinstance(extra, dict):
        raise ValueError("Recado inválido")
    if para is not None and (not isinstance(para, list) or not para or any(not isinstance(p, str) for p in para)):
        raise ValueError("Escolha para quem é")
    if tipo == "desafio":
        if extra.get("d") not in DESAFIOS:
            raise ValueError("Desafio inválido")
        limpo = {"d": extra["d"]}
    elif tipo == "passeio":
        minutos = extra.get("min")
        if isinstance(minutos, bool) or not isinstance(minutos, int) or not 1 <= minutos <= 600:
            raise ValueError("Confira o tempo do passeio")
        limpo = {"id": chave_valida(extra.get("id")), "min": minutos, "bike": extra.get("bike") is True, "dia": data_valida(extra.get("dia"))}
    else:
        limpo = {}
    return {"tipo": tipo, "para": para, "dados": limpo}


def sem_dados_escondidos(foto: bytes) -> bytes:
    """Tira do JPEG tudo que o celular grava junto (lugar, aparelho, hora)."""
    if foto[:2] != b"\xff\xd8":
        raise ValueError("Use uma foto em JPEG")
    saida, i = bytearray(b"\xff\xd8"), 2
    while i + 4 <= len(foto):
        if foto[i] != 0xFF:
            raise ValueError("Não consegui abrir a foto")
        marca = foto[i + 1]
        if marca == 0xDA:  # daqui em diante é só a imagem
            return bytes(saida + foto[i:])
        tamanho = int.from_bytes(foto[i + 2:i + 4], "big")
        if tamanho < 2:
            break
        if not (0xE1 <= marca <= 0xEF or marca == 0xFE):
            saida += foto[i:i + 2 + tamanho]
        i += 2 + tamanho
    raise ValueError("Não consegui abrir a foto")


def validar_post(dados: dict) -> dict:
    if set(dados) - {"desafio", "texto", "foto"} or dados.get("desafio") not in DESAFIOS:
        raise ValueError("Campo desconhecido")
    texto, foto = dados.get("texto"), dados.get("foto")
    if not isinstance(texto, str) or not texto.strip():
        raise ValueError("Escolha ou escreva uma frase")
    if foto is not None:
        if not isinstance(foto, str) or len(foto) > FOTO_MAXIMA * 4 / 3 + 8:
            raise ValueError("A foto ficou grande demais")
        try:
            foto = sem_dados_escondidos(base64.b64decode(foto, validate=True))
        except binascii.Error:
            raise ValueError("Não consegui abrir a foto")
    return {"desafio": dados["desafio"], "texto": re.sub(r"\s+", " ", texto).strip()[:120], "foto": foto}


def post_para(doc: dict, eu: str) -> dict:
    """Só quem pôs a foto vê os carinhos; os outros veem o próprio. Sem contagem."""
    carinhos = doc.get("carinhos") or {}
    meu = doc["membro_id"] == eu
    return {
        "chave": doc["chave"], "nome": doc["nome"], "desafio": doc["desafio"], "texto": doc["texto"], "foto": bool(doc.get("foto")),
        "em": doc["em"], "meu": meu, "carinho": (carinhos.get(eu) or {}).get("f"),
        "carinhos": [{"nome": c["nome"], "f": c["f"]} for c in carinhos.values()] if meu else [],
    }
