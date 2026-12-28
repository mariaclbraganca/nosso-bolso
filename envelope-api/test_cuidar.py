from datetime import date, datetime, timedelta, timezone

import pytest

from ia_cuidar import despensa, regras, router_familia
from ia_cuidar.router_jejum_registro import horarios

AGORA = datetime(2026, 3, 10, 12, tzinfo=timezone.utc)


def _h(ini, fim):
    return {"iniciado_em": ini.isoformat(), "finalizado_em": fim.isoformat()}


def test_datas_e_periodo():
    assert regras.data_valida("2026-02-28") == "2026-02-28"
    for ruim in ("2026-02-30", "28/02/2026", "", None, "20260228"):
        with pytest.raises(ValueError):
            regras.data_valida(ruim)
    with pytest.raises(ValueError):
        regras.periodo("2026-03-02", "2026-03-01")
    with pytest.raises(ValueError):
        regras.periodo("2025-01-01", "2026-01-01")


def test_campos_estranhos_e_comandos_do_banco_nao_entram():
    for ruim in ({}, {"membro_id": "x"}, {"familia_id": "x"}, {"anamnese": {"$set": 1}}, {"anamnese": {"a.b": 1}}):
        with pytest.raises(ValueError):
            regras.so_permitidos(ruim, regras.SECOES_PERFIL)
    with pytest.raises(ValueError):
        regras.so_permitidos({"anamnese": {"x": "a" * 70_000}}, regras.SECOES_PERFIL)
    plano = {"plano": {"fim": True, "r": {"cond": ["nada"], "quais": [{"n": "Remédio inventado", "c": "", "f": "dia"}]}, "trocas": {"almoco-arroz": "macarrao"}}}
    assert regras.so_permitidos(plano, regras.SECOES_PERFIL)


def test_agua_do_dia():
    assert regras.validar_dia({"agua_ml": 0})
    for ruim in (-1, 8001, "250", True):
        with pytest.raises(ValueError):
            regras.validar_dia({"agua_ml": ruim})


def test_exame_guarda_so_numeros():
    ok = regras.validar_exame({"data": "2026-01-05", "itens": {"ferr": {"valor": 18, "de": 30, "ate": 300, "unidade": "ng/mL", "nome": "Fulano"}}})
    assert ok["itens"]["ferr"] == {"valor": 18, "de": 30, "ate": 300, "unidade": "ng/mL"}
    amanha = (date.today() + timedelta(days=1)).isoformat()
    for ruim in ({"data": amanha, "itens": {"ferr": {"valor": 1}}}, {"data": "2026-01-05", "itens": {}},
                 {"data": "2026-01-05", "itens": {"ferr": {"valor": "18"}}}, {"data": "2026-01-05", "itens": {"ferr": {}}},
                 {"data": "2026-01-05", "itens": {"ferr": {"valor": 1}}, "nome": "x"}):
        with pytest.raises(ValueError):
            regras.validar_exame(ruim)


def test_jejum_para_em_18_horas():
    assert regras.meta_jejum(None) is None
    assert regras.meta_jejum(18) == 18
    for ruim in (9, 18.5, 24, "x"):
        with pytest.raises(ValueError):
            regras.meta_jejum(ruim)


def test_horario_do_banco_com_fracao_curta():
    assert regras.instante("2026-12-25T21:01:37.84081+00:00").microsecond == 840810
    assert regras.instante("2026-12-25T21:01:37Z").tzinfo is not None


def test_horarios_do_jejum():
    ini = AGORA - timedelta(hours=14)
    assert horarios(_h(ini, AGORA), AGORA) == (ini, AGORA)
    for a, b in ((AGORA, ini), (ini, AGORA + timedelta(hours=1)), (AGORA - timedelta(hours=50), AGORA)):
        with pytest.raises(ValueError):
            horarios(_h(a, b), AGORA)
    with pytest.raises(ValueError):
        horarios({"iniciado_em": "2026-03-10T01:00:00", "finalizado_em": "2026-03-10T10:00:00"}, AGORA)
    with pytest.raises(ValueError):
        horarios({}, AGORA)


HOJE = date(2026, 3, 10)


def _cupom(dia, *nomes, status="ativo"):
    return {"data_compra": dia, "itens": [{"nome_padronizado": n, "status_consumo": status} for n in nomes]}


def test_despensa_reconhece_so_o_alimento():
    for nome, chave in (("OVOS BRANCOS 30UN", "ovos"), ("Feijão Carioca 1kg", "feijao"), ("FILE PEITO FRANGO", "frango"),
                        ("Maçã Gala", "fruta"), ("TOMATE KG", "legumes"), ("IOG NATURAL", "iogurte"), ("Suco de laranja", None),
                        ("Extrato de tomate", None), ("Ovo de Páscoa chocolate", None), ("Ração frango", None), ("", None), (None, None)):
        assert despensa.reconhecer(nome) == chave, nome


def test_despensa_vale_o_registro_mais_novo():
    d = despensa.montar([_cupom("2026-03-01", "Arroz"), _cupom("2026-02-20", "Banana")], {}, HOJE)
    assert d["arroz"] == {"tem": True, "em": "2026-03-01", "origem": "cupom", "duvida": False}
    assert d["fruta"]["duvida"] is True and d["ovos"]["tem"] is None
    marca = {"arroz": {"tem": False, "em": "2026-03-05"}}
    assert despensa.montar([_cupom("2026-03-01", "Arroz")], marca, HOJE)["arroz"]["tem"] is False
    assert despensa.montar([_cupom("2026-03-06", "Arroz")], marca, HOJE)["arroz"]["tem"] is True
    assert despensa.montar([_cupom("2026-03-05", "Arroz")], marca, HOJE)["arroz"]["tem"] is False
    assert despensa.montar([_cupom("2026-03-01", "Arroz", status="acabou"), _cupom("ruim", "Ovos")], {}, HOJE)["arroz"]["tem"] is None


def test_leitura_do_prato_nao_inventa_alimento():
    r = regras.limpar_prato({"itens": {"arroz": 112.4, "feijao": 0, "lasanha": 200, "ovos": "50", "suco": 9999, "azeite": 3}, "outros": ["lasanha", None]})
    # os gramas valem; as medidas vão junto para o aplicativo que ainda não atualizou
    assert r == {"gramas": {"arroz": 112, "azeite": 3}, "itens": {"arroz": 4.5, "azeite": 0.5}, "outros": ["lasanha"]}
    f = regras.limpar_prato({"itens": {"ameixa": 120, "maca": 130, "banana": 90}})
    assert f["gramas"] == {"ameixa": 120, "maca": 130, "banana": 90}
    assert f["itens"] == {"fruta": 2, "banana": 1}, "o aplicativo anterior só conhece fruta e banana"
    assert regras.validar_refeicao({"i": {"ameixa": 2}, "g": {"ameixa": 120}})["g"] == {"ameixa": 120}
    assert regras.limpar_prato({"itens": ["arroz"], "outros": "x"}) == {"itens": {}, "gramas": {}, "outros": []}


def test_leitura_da_receita():
    r = regras.limpar_receita({"nome": " Bolo ", "ingredientes": ["2 ovos", ""], "modo": "Misture\nAsse", "minutos": 9999, "serve": 4})
    assert r == {"nome": "Bolo", "ingredientes": "2 ovos", "modo": "Misture\nAsse", "minutos": None, "serve": 4}


def test_refeicao_da_mesa():
    ok = regras.validar_refeicao({"q": "Almoço", "t": "Arroz", "h": "12:30", "i": {"arroz": 4, "x": 1}, "peso": 80})
    assert ok == {"q": "Almoço", "t": "Arroz", "h": "12:30", "i": {"arroz": 4}}
    assert regras.validar_refeicao({"i": {"arroz": 6}, "g": {"arroz": 150, "ovos": 50}})["g"] == {"arroz": 150}
    for ruim in (None, {"i": {"arroz": 4}, "g": {"arroz": 5000}}, {"i": {"arroz": 4}, "g": {"arroz": "150"}}, {}, {"i": {}}, {"i": {"arroz": -1}}, {"i": {"arroz": True}}):
        with pytest.raises(ValueError):
            regras.validar_refeicao(ruim)


def test_meta_da_familia_so_soma_quem_quer():
    casa = {"a": "Ana", "b": "Bia", "c": "Caio"}
    dias = [
        {"membro_id": "a", "data": "2026-03-09", "treinos": [{"p": "yoga"}, {"p": "forca"}]},
        {"membro_id": "b", "data": "2026-03-10", "treinos": [{"p": "respirar"}]},
        {"membro_id": "b", "data": "2026-03-09", "treinos": []},
        {"membro_id": "c", "data": "2026-03-10", "treinos": [{"p": "yoga"}]},
        {"membro_id": "de fora", "data": "2026-03-10", "treinos": [{"p": "yoga"}]},
    ]
    r = router_familia.somar(casa, {"c"}, dias, "2026-03-10", "a")
    assert r == {"somados": 2, "meta": 6, "hoje": ["Bia"], "participo": True}
    # quem prefere sozinho não aparece para ninguém, nem é contado
    assert router_familia.somar(casa, {"a", "b", "c"}, dias, "2026-03-10", "c") == {
        "somados": 0, "meta": 0, "hoje": [], "participo": False}
