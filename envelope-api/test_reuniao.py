from datetime import date

import pytest

from ia_cuidar import regras, reuniao

HOJE = date(2026, 3, 15)


def _compra(dia, *itens):
    return {"data_compra": dia, "itens": [{"nome_original": n, "status_consumo": s} for n, s in itens]}


def test_grupos_da_comida():
    casos = {"BATATA INGLESA": 0, "ARROZ T1 5KG": 0, "OVOS BRANCOS C/30": 0, "PAO FRANCES": 1, "QUEIJO MUSSARELA": 1,
             "BATATA PALHA": 2, "REFRIGERANTE 2L": 2, "BISCOITO": 2, "GELATINA MORANGO": 2, "MORTADELA": 2, "SABAO EM PO": None, "": None}
    assert {k: reuniao.grupo_da_comida(k) for k in casos} == casos


def test_comida_da_semana_e_da_anterior():
    r = reuniao.comida([
        _compra("2026-03-15", ("COUVE", None), ("REFRIGERANTE 2L", None), ("DETERGENTE", None)),
        _compra("2026-03-09", ("TOMATE", "estragou")), _compra("2026-03-08", ("ARROZ 5KG", None)),
        _compra("2026-03-01", ("BANANA", None)), _compra("2026-03-16", ("BANANA", None)), _compra(None, ("BANANA", None))], HOJE)
    assert r == {"agora": [2, 0, 1], "antes": [1, 0, 0], "folha": True, "estragou": ["Tomate"]}
    assert reuniao.comida([], HOJE)["agora"] == [0, 0, 0]


def test_movimento_so_conta_corpo_em_movimento():
    r = reuniao.movimento([{"treinos": [{"p": "forca"}, {"p": "respirar"}, {"p": "bicicleta"}]}, {"treinos": None}, {"treinos": [{"p": "outra coisa"}, "x"]}])
    assert r == {"treinos": 1, "caminhadas": 0, "bicicleta": 1}
    assert reuniao.movimento([{"treinos": [{"p": "corda"}]}])["treinos"] == 1


def test_combinado():
    certo = {"texto": " Caminhar  juntos ", "quem": "", "dia": "2026-03-21"}
    assert reuniao.validar_combinado(certo, {"a"}) == {"texto": "Caminhar juntos", "quem": "", "dia": "2026-03-21", "como": None}
    for ruim in ({}, {**certo, "texto": " "}, {**certo, "quem": "de fora"}, {**certo, "dia": "x"}, {**certo, "como": "sim"}, {**certo, "familia_id": "z"}, {**certo, "texto": {"$set": 1}}):
        with pytest.raises(ValueError):
            reuniao.validar_combinado(ruim, {"a"})


def test_ajuste_e_retrato():
    assert reuniao.validar_ajuste({"hora": 19}) == {"hora": 19}
    assert reuniao.validar_ajuste({"pular": "2026-03-15", "em": "2026-03-16T18"}) == {"mudou": {"domingo": "2026-03-15", "em": "2026-03-16T18"}}
    for ruim in ({}, {"hora": 6}, {"hora": True}, {"hora": "18"}, {"pular": "x"}, {"pular": "2026-03-15", "em": "amanhã"}, {"outra": 1}):
        with pytest.raises(ValueError):
            reuniao.validar_ajuste(ruim)
    assert reuniao.validar_semana({"gasto": 10, "fecha": 20.005, "combinado": 0})["gasto"] == 10
    for ruim in ({"gasto": -1, "fecha": 1, "combinado": 1}, {"gasto": 1}, {"gasto": 1, "fecha": 1, "combinado": 1, "saldo": 1}):
        with pytest.raises(ValueError):
            reuniao.validar_semana(ruim)
    assert len(reuniao.so_recentes({f"2026-{i:03}": {} for i in range(40)})) == reuniao.SEMANAS


def test_combinado_antigo_sai_da_tela():
    g = {"velho-123": {"dia": "2026-02-20", "em": "2026-02-15"}, "novo-1234": {"dia": "2026-03-21", "em": "2026-03-15"}, "meio-1234": {"dia": "2026-03-10", "em": "2026-03-08"}}
    assert [c["chave"] for c in reuniao.combinados_visiveis(g, HOJE)] == ["meio-1234", "novo-1234"]


def test_rota_exige_login_e_rotina_e_do_dono():
    from fastapi.testclient import TestClient
    from main import app
    assert TestClient(app).get("/api/v1/cuidar/reuniao").status_code in (401, 403)
    assert regras.so_permitidos({"rotina": {"acorda": 420}}, regras.SECOES_PERFIL)
