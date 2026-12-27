from datetime import date

import pytest

from ia_cuidar import precos, regras
from ia_cuidar.router_extra import nome_valido
from ia_cuidar.router_sonhos import validar_sonho


def _compra(dia, *itens):
    return {"data_compra": dia, "itens": [{"nome_original": n, "quantidade": q, "unidade": u, "valor_total_item": v} for n, q, u, v in itens]}


COMPRAS = [
    _compra("2026-01-10", ("CAFE TORRADO 500G", 1, "un", 20.0), ("BATATA INGLESA", 2, "kg", 10.0)),
    _compra("2026-02-10", ("CAFE TORRADO 250G", 2, "un", 22.0)),
    _compra("2026-03-05", ("CAFE TORRADO 500G", 1, "un", 18.0), ("BATATA INGLESA", 1, "kg", 6.0), ("SABAO EM PO 1KG", 1, "un", 9.0)),
]


def test_preco_e_por_quilo_qualquer_que_seja_o_pacote():
    r = precos.montar(COMPRAS, date(2026, 3, 20))
    cafe = next(p for p in r["produtos"] if p["chave"] == "cafe")
    assert cafe["medida"] == "kg"
    assert cafe["historico"] == [{"mes": "2026-01", "preco": 40.0}, {"mes": "2026-02", "preco": 44.0}]
    assert {p["chave"] for p in r["produtos"]} == {"cafe", "batata"}  # sabão não é comida


def test_economia_mostra_tambem_o_que_saiu_mais_caro():
    r = precos.montar(COMPRAS, date(2026, 3, 20))
    por = {t["nome"]: t for t in r["mes"]}
    assert por["Café"] == {"nome": "Café", "pagou": 18.0, "costume": 21.0}
    assert por["Batata"] == {"nome": "Batata", "pagou": 6.0, "costume": 5.0}
    assert r["economia"] == 2.0


def test_preco_absurdo_ou_sem_quantidade_nao_entra_na_conta():
    compras = COMPRAS[:2] + [_compra("2026-03-05", ("CAFE TORRADO 500G", 1, "un", 180.0), ("CAFE TORRADO", 1, "un", 15.0))]
    assert precos.montar(compras, date(2026, 3, 20))["mes"] == []
    assert precos.montar([], date(2026, 3, 20)) == {"produtos": [], "mes": [], "economia": 0}


def test_produto_so_deste_mes_aparece_sem_virar_economia():
    r = precos.montar(COMPRAS[:1], date(2026, 1, 20))
    assert r["mes"] == [] and len(r["produtos"]) == 2 and r["produtos"][0]["historico"][0]["mes"] == "2026-01"


def test_sonho():
    s = validar_sonho({"nome": " Ver o mar ", "passo": "Escolher o mês", "feitos": [str(i) for i in range(30)]})
    assert s["nome"] == "Ver o mar" and len(s["feitos"]) == 20 and s["meta"] == ""
    for ruim in ({}, {"nome": " "}, {"nome": "x", "familia_id": "y"}, {"nome": {"$set": 1}}, {"nome": "x", "feitos": [1]}):
        with pytest.raises(ValueError):
            validar_sonho(ruim)


def test_arquivo_extra_nao_sai_da_pasta():
    assert nome_valido("aula-01.mp4")
    for ruim in ("../a.mp4", "a.py", "", None, "a/b.ogg", "A.mp4", "a.mp4\n"):
        with pytest.raises(ValueError):
            nome_valido(ruim)


def test_novas_secoes_sao_do_dono():
    assert regras.so_permitidos({"mente": {"comb": {}}, "ajudas": {"letra": 1}, "lazer": {}, "extra": {}}, regras.SECOES_PERFIL)
    assert regras.validar_dia({"seu_dia": {"modo": "normal", "feitos": []}, "mente": [{"h": "10:00", "k": "bem"}]})


def test_rotas_novas_exigem_login():
    from fastapi.testclient import TestClient
    from main import app
    c = TestClient(app)
    for rota in ("/meta-gasto/2026-01", "/api/v1/compras/precos", "/api/v1/cuidar/sonhos", "/api/v1/cuidar/extra", "/api/v1/cuidar/extra/arquivo/a.mp4"):
        assert c.get(rota).status_code in (401, 403), rota
