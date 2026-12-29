import asyncio

import httpx

from ia_saude import gemini_client


def test_junta_a_resposta_que_vem_em_partes(monkeypatch):
    partes = [{"text": "pensando", "thought": True}, {"text": '{"itens": ['}, {"text": "]}"}]

    def responde(_):
        return httpx.Response(200, json={"candidates": [{"content": {"parts": partes}}]})
    original = httpx.AsyncClient
    monkeypatch.setattr(gemini_client.httpx, "AsyncClient", lambda **_: original(transport=httpx.MockTransport(responde)))
    monkeypatch.setenv("GEMINI_API_KEY", "chave-de-teste")
    assert asyncio.run(gemini_client.chamar_gemini({})) == '{"itens": []}'
