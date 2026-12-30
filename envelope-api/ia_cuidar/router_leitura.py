"""Leitura de prato, receita e compra por foto ou voz. A IA só sugere: a pessoa
confere tudo antes de guardar, e sem IA o app abre a mesma tela em branco."""
from __future__ import annotations

import base64
import json
import logging

from fastapi import APIRouter, Depends, HTTPException

from auth import AuthUser, get_current_user
from ia_cuidar import comida_texto, cupom_foto, cupom_refeicao, despensa, regras
from ia_saude.gemini_client import chamar_gemini

router = APIRouter(prefix="/ler", tags=["cuidar"])
logger = logging.getLogger(__name__)
TIPOS = {"image/jpeg", "image/png", "image/webp"}

_NOMES = {
    "batata": "batata, mandioca ou purê", "salada": "folhas e tomate", "legumes": "legumes cozidos", "fruta": "só quando não dá para saber qual é; senão use o nome dela",
    "carne": "boi, porco ou linguiça", "azeite": "azeite, óleo ou manteiga", "doce": "bolo, doce ou chocolate", "pizza": "pizza, lanche ou salgado",
    "maca": "maçã", "mamao": "mamão", "melao": "melão", "pessego": "pêssego", "maracuja": "maracujá", "ameixaseca": "ameixa seca", "passa": "uva-passa",
}
_CHAVES = "; ".join(f"{k}{f' ({_NOMES[k]})' if k in _NOMES else ''}, 1 medida pesa {g} g" for k, g in regras.ALIMENTOS.items())
_PRATO = f"""Você identifica comida brasileira numa foto e estima o peso de cada uma em gramas, já pronta, como está no prato.
Use só estas chaves: {_CHAVES}.
A medida serve de régua: colher de sopa cheia para arroz, aveia, farofa, batata e legumes; concha para feijão e sopa; filé ou bife para carnes; unidade para pão, ovo e a maioria das frutas; fatia para mamão, melancia e abacaxi.
Diga o nome de cada fruta. O peso é só da parte que se come, sem casca nem caroço.
Compare com o tamanho do prato (perto de 26 cm), dos talheres e dos copos, e pense na altura da comida.
Responda só JSON: {{"itens": {{"chave": gramas}}, "outros": ["comida que não cabe em nenhuma chave"]}}.
Gramas em número inteiro. Na dúvida se a comida está ali, não inclua.
Sem comida na foto: {{"itens": {{}}, "outros": []}}. Não escreva sobre pessoas, calorias ou opinião."""
_COMPRA = f"""Você olha uma foto de geladeira, sacola ou despensa. Diga quais destes itens aparecem com certeza:
{", ".join(despensa.ITENS)} (legumes inclui verduras; feijao inclui lentilha). Responda só JSON: {{"itens": ["chave"]}}."""
_RECEITA = """Copie a receita desta foto (caderno, papel ou tela), sem inventar nada. Responda só JSON:
{"nome": "", "ingredientes": ["um por item, com quantidade"], "modo": ["um passo por item"], "minutos": null, "serve": null}.
O que não der para ler, deixe vazio."""


def _json(texto: str) -> dict:
    dados = json.loads(texto[texto.index("{"):texto.rindex("}") + 1])
    if not isinstance(dados, dict):
        raise ValueError("resposta sem objeto")
    return dados


async def _ler(payload: dict, pergunta: str, tamanho: int = 4096) -> dict | None:
    """None quando a IA falha: o app segue com a pessoa preenchendo."""
    imagem, tipo = payload.get("imagem"), payload.get("tipo")
    if tipo not in TIPOS or not isinstance(imagem, str) or not 100 < len(imagem) <= 6_000_000:
        raise HTTPException(status_code=422, detail="Foto inválida. Tente de novo com outra foto.")
    try:
        base64.b64decode(imagem, validate=True)
    except ValueError:
        raise HTTPException(status_code=422, detail="Foto inválida. Tente de novo com outra foto.")
    try:
        return _json(await chamar_gemini({
            "contents": [{"parts": [{"inline_data": {"mime_type": tipo, "data": imagem}}, {"text": pergunta}]}],
            "generationConfig": {"temperature": 0, "maxOutputTokens": tamanho},
        }))
    except Exception as erro:  # rede, cota, resposta estranha
        logger.warning("leitura por foto falhou: %s", type(erro).__name__)
        return None


@router.post("/prato")
async def ler_prato(payload: dict, user: AuthUser = Depends(get_current_user)):
    """Prato ou cupom do que foi comprado para comer: "cupom" é null quando é prato."""
    lido = await _ler(payload, _PRATO + cupom_refeicao.PERGUNTA, 8192)
    return {"leu": lido is not None, **regras.limpar_prato(lido or {}), "cupom": cupom_refeicao.limpar(lido or {})}


@router.post("/texto")
async def ler_texto(payload: dict, user: AuthUser = Depends(get_current_user)):
    """O que a pessoa escreveu que comeu. As calorias saem da tabela TACO, não da IA."""
    texto = payload.get("texto")
    if not isinstance(texto, str) or not texto.strip() or len(texto) > 300:
        raise HTTPException(status_code=422, detail="Escreva o que você comeu, em até 300 letras.")
    try:
        lido = _json(await chamar_gemini({
            "contents": [{"parts": [{"text": comida_texto.pergunta(texto)}]}],
            "generationConfig": {"temperature": 0, "maxOutputTokens": 8192},
        }))
    except Exception as erro:  # rede, cota, resposta estranha: o app lê sozinho
        logger.warning("leitura de texto falhou: %s", type(erro).__name__)
        return {"leu": False, "itens": []}
    return {"leu": True, "itens": comida_texto.limpar(lido)}


@router.post("/compra")
async def ler_compra(payload: dict, user: AuthUser = Depends(get_current_user)):
    lido = await _ler(payload, _COMPRA)
    itens = (lido or {}).get("itens")
    return {"leu": lido is not None, "itens": [k for k in despensa.ITENS if isinstance(itens, list) and k in itens]}


@router.post("/cupom")
async def ler_cupom(payload: dict, user: AuthUser = Depends(get_current_user)):
    """leu=false é falha da leitura; leu=true sem itens é foto sem nada legível."""
    lido = await _ler(payload, cupom_foto.PERGUNTA, 24_000)
    return {"leu": lido is not None, **cupom_foto.limpar_cupom(lido or {})}


@router.post("/receita")
async def ler_receita(payload: dict, user: AuthUser = Depends(get_current_user)):
    lido = await _ler(payload, _RECEITA)
    return {"leu": lido is not None, **regras.limpar_receita(lido or {})}
