import base64
from datetime import datetime, timezone

import pytest

from ia_cuidar import regras_casa as r


def _jpeg(*extras: bytes) -> bytes:
    def parte(marca, corpo):
        return bytes([0xFF, marca]) + (len(corpo) + 2).to_bytes(2, "big") + corpo
    return b"\xff\xd8" + parte(0xE0, b"JFIF\0") + b"".join(parte(0xE1, e) for e in extras) + parte(0xDB, b"\x01" * 64) + b"\xff\xda\x00\x04abIMAGEM\xff\xd9"


def test_a_foto_perde_o_lugar_e_continua_inteira():
    limpa = r.sem_dados_escondidos(_jpeg(b"Exif\0\0GPS-LUGAR", b"http://ns.adobe.com/xap"))
    assert b"GPS-LUGAR" not in limpa and b"adobe" not in limpa
    assert limpa == _jpeg()
    for ruim in (b"", b"\x89PNG....", b"\xff\xd8\xff", b"\xff\xd8\xff\xe1\x00\x00aaaa"):
        with pytest.raises(ValueError):
            r.sem_dados_escondidos(ruim)


def test_post_leva_so_foto_frase_e_desafio():
    p = r.validar_post({"desafio": "chegada", "texto": "  Cheguei!\n ", "foto": base64.b64encode(_jpeg(b"Exif")).decode()})
    assert p == {"desafio": "chegada", "texto": "Cheguei!", "foto": _jpeg()}
    for ruim in ({"desafio": "chegada", "texto": "x", "min": 30}, {"desafio": "chegada", "texto": "x", "humor": "bem"}, {"desafio": "outro", "texto": "x"},
                 {"desafio": "novo", "texto": " "}, {"desafio": "novo", "texto": "x", "foto": "%%%"}, {"desafio": "novo", "texto": "x", "foto": "A" * 1_000_000}):
        with pytest.raises(ValueError):
            r.validar_post(ruim)


def test_carinho_aparece_so_para_quem_pos_a_foto():
    doc = {"chave": "a" * 8, "membro_id": "u1", "nome": "Bia", "desafio": "novo", "texto": "Oi", "em": datetime.now(timezone.utc), "carinhos": {"u2": {"f": 1, "nome": "Caio"}}}
    assert r.post_para(doc, "u1")["carinhos"] == [{"nome": "Caio", "f": 1}]
    assert r.post_para(doc, "u2")["carinho"] == 1 and r.post_para(doc, "u2")["carinhos"] == []
    assert r.post_para(doc, "u3")["carinho"] is None and "membro_id" not in r.post_para(doc, "u3")


def test_recado_e_estado():
    assert r.validar_recado({"tipo": "almoco"}) == {"tipo": "almoco", "para": None, "dados": {}}
    p = {"id": "abcdef12", "min": 30, "bike": True, "dia": "2026-01-05"}
    assert r.validar_recado({"tipo": "passeio", "para": ["u2"], "dados": {**p, "km": 9, "dor": 1}})["dados"] == p
    for ruim in ({"tipo": "x"}, {"tipo": "almoco", "texto": "oi"}, {"tipo": "desafio", "dados": {"d": "y"}}, {"tipo": "passeio", "dados": {**p, "min": True}}, {"tipo": "ajuda", "para": []}):
        with pytest.raises(ValueError):
            r.validar_recado(ruim)
    assert r.validar_estado({"estado": "ajuda"}) == "ajuda" and r.validar_estado({"estado": ""}) == ""
    with pytest.raises(ValueError):
        r.validar_estado({"estado": "humor"})


def test_rotas_exigem_login():
    from fastapi.testclient import TestClient
    from main import app
    c = TestClient(app)
    for rota in ("/api/v1/cuidar/recados", "/api/v1/cuidar/mural", "/api/v1/cuidar/mural/abcdefgh/foto"):
        assert c.get(rota).status_code in (401, 403), rota
