"""Alimentos da casa: reconhecer o cupom, saber quanto dura e guardar o que a família marca."""
from datetime import date

import pytest

from ia_cuidar import consumo, cupom_foto
from ia_cuidar.alimentos_casa import LISTA, achar, chave_de, quanto_veio
from ia_cuidar.router_alimentos import aplicar, conferir

HOJE = date(2026, 3, 30)


def item(nome, q=1, u="un"):
    return {"nome_original": nome, "nome_padronizado": nome, "quantidade": q, "unidade": u}


def cupom(dia, *itens):
    return {"data_compra": dia, "itens": list(itens)}


@pytest.mark.parametrize("nome,chave", [
    ("BATATA INGLESA kg", "batata"), ("Batata Doce Kg", "batata-doce"), ("BATAT PALH 120", "batata-palha"), ("BATATA FRITA 62GR", None),
    ("TOMATE COMUM kg", "tomate"), ("EXTRATO TOMATE 300GR", "molho-de-tomate"), ("LEITE UHT DESN 1L", "leite"), ("Leite Cond 395g", "leite-condensado"),
    ("CREME LEITE TP 200G", "creme-de-leite"), ("MARGARINA 500G CREME LEITE C/SAL", "margarina"), ("PAO DE QUEIJO 800GR", "pao-de-queijo"),
    ("QJO MUSSARELA", "queijo-mussarela"), ("Pao De Forma", "pao-de-forma"), ("PAO FRANCES", "pao-frances"), ("MAC INST PC 80G TOMATE SUAVE", "macarrao-instantaneo"),
    ("FILE PEITO FGO 1kg", "frango"), ("Ling Tosc Frango Fri", "linguica"), ("OVO 30UNI", "ovos"), ("Suco de laranja", "suco"), ("SAB BARRA 85G OLEO", None),
    ("SAB BR 80G MANGA ROSA", None), ("OLEO SOJA 900ML", "oleo"), ("ALHO A GRANEL kg", "alho"), ("Maçã Gala", "maca"), ("PALETA BOVINA BDJ", "carne-bovina"),
    ("Refresco em Pó Sabor Uva", "refresco-em-po"), ("Refrigerante 2L Laranja", "refrigerante"), ("Mistura para bolo 400 g Milho", "mistura-para-bolo"),
    ("Mistura para bolo chocolate", "mistura-para-bolo"), ("Chocolate ao leite", None), ("Macarrão Instantâneo Tomate", "macarrao-instantaneo"),
    ("Ração frango", None), ("", None), (None, None),
])
def test_reconhece_o_nome_do_cupom(nome, chave):
    assert achar(nome) == chave


def test_todo_nome_da_lista_e_achado_por_ele_mesmo():
    for chave, a in LISTA.items():
        assert achar(a["nome"]) == chave == chave_de(a["nome"])


def test_quantidade_na_medida_certa():
    assert quanto_veio("batata", ["BATATA kg"], 1.5, "kg") == 1500
    assert quanto_veio("arroz", ["ARROZ 5KG TP1"], 1, "un") == 5000
    assert quanto_veio("leite", ["LEITE UHT 1L"], 6, "un") == 6000 and quanto_veio("leite", ["LEITE UHT"], 2, "un") == 2000
    assert quanto_veio("ovos", ["OV BCO C/30"], 2, "un") == 60 and quanto_veio("ovos", ["OVOS DZ"], 1, "un") == 12
    assert quanto_veio("ovos", ["OVOS BRANCOS"], 1, "un") is None and quanto_veio("ovos", ["OVOS"], 12, "un") == 12
    assert quanto_veio("ovos", ["OVO 30UNI"], 1, "un") == 30 and quanto_veio("alface", ["ALFACE"], 2, "un") == 2
    assert quanto_veio("cafe", ["CAFE"], 1, "un") is None and quanto_veio("batata", ["x"], "abc", "kg") is None


def test_quanto_dura_pela_proxima_compra():
    r = consumo.montar([cupom("2026-03-01", item("Batata", 3, "kg")), cupom("2026-03-25", item("Batata", 1, "kg"))], {}, HOJE)["batata"]["ritmo"]
    assert (r["quanto"], r["dias"], r["por_dia"], r["certo"]) == (3000, 24, 125, False)


def test_acabou_vale_mais_que_a_proxima_compra():
    marca = {"batata": {"tem": False, "em": "2026-03-13", "fins": ["2026-03-13"]}}
    d = consumo.montar([cupom("2026-03-01", item("Batata", 3, "kg")), cupom("2026-03-25", item("Batata", 1, "kg"))], marca, HOJE)["batata"]
    assert d["ritmo"]["dias"] == 12 and d["ritmo"]["certo"] is True and d["tem"] is True


def test_intervalo_que_nao_ensina():
    longe = [cupom("2025-11-01", item("Batata", 3, "kg")), cupom("2026-03-25", item("Batata", 1, "kg"))]
    assert "ritmo" not in consumo.montar(longe, {}, HOJE)["batata"], "faltou cupom no meio"
    perto = [cupom("2026-03-22", item("Batata", 3, "kg")), cupom("2026-03-25", item("Batata", 1, "kg"))]
    assert "ritmo" not in consumo.montar(perto, {}, HOJE)["batata"], "é o mesmo estoque"
    sem = [cupom("2026-03-01", item("Café")), cupom("2026-03-25", item("Café"))]
    assert "ritmo" not in consumo.montar(sem, {}, HOJE)["cafe"], "não sabe quanto veio"


def test_comprei_e_cupom_da_mesma_compra_contam_uma_vez():
    entradas = [{"em": "2026-03-02", "quanto": 3000}, {"em": "2026-03-20", "quanto": 1000}]
    e = consumo._entradas([(date(2026, 3, 1), 3000.0)], entradas)
    assert e == [(date(2026, 3, 1), 3000.0), (date(2026, 3, 20), 1000)]


def test_tem_acabou_ou_ninguem_sabe():
    d = consumo.montar([cupom("2026-03-29", item("Alface")), cupom("2026-03-01", item("Banana", 1, "kg")), cupom("2026-04-20", item("Uva", 1, "kg"))],
                       {"cafe": {"tem": False, "em": "2026-03-02"}, "sushi": {"nome": "Sushi", "grupo": "novo", "tem": True, "em": "2026-03-29"},
                        "alface": {"fora": True}}, HOJE)
    assert set(d) == {"banana", "cafe", "sushi"}, "o que tiraram e o que é do futuro não aparecem"
    assert d["banana"]["tem"] is None and d["cafe"]["tem"] is False and d["sushi"]["nome"] == "Sushi"


def test_marcar_e_desfazer_no_mesmo_dia():
    h = "2026-03-30"
    acabou = aplicar({"tem": True, "em": "2026-03-01"}, {"tem": False}, h)
    assert acabou["fins"] == [h]
    assert aplicar(acabou, {"tem": True}, h)["fins"] == []
    comprei = aplicar(acabou, {"tem": True, "quanto": 2000}, h)
    assert comprei["entradas"] == [{"em": h, "quanto": 2000}]
    voltou = aplicar(comprei, {"tem": False}, h)
    assert voltou["entradas"] == [] and voltou["fins"] == []
    assert aplicar({"por_dia": 100}, {"por_dia": 0}, h) == {}


def test_levar_para_a_lista_nao_diz_que_acabou():
    h = "2026-03-30"
    quer = aplicar({"tem": True, "em": "2026-03-01"}, {"levar": True}, h)
    assert quer == {"tem": True, "em": "2026-03-01", "levar": h}
    assert "levar" not in aplicar(quer, {"levar": False}, h) and "levar" not in aplicar(quer, {"tem": True}, h)
    assert consumo.montar([], {"cafe": quer}, HOJE)["cafe"].get("levar") is True
    with pytest.raises(ValueError):
        conferir({"cafe": {"levar": "sim"}})


def test_pedido_estranho_e_recusado():
    conferir({"batata": {"tem": True, "quanto": 2000}, "sushi": {"tem": True, "nome": "Sushi", "grupo": "novo"}})
    for ruim in ({}, {"batata": {}}, {"a.b": {"tem": True}}, {"$x": {"tem": True}}, {"batata": {"tem": "sim"}}, {"batata": {"x": 1}},
                 {"batata": {"tem": True, "quanto": -1}}, {"sushi": {"tem": True, "nome": "Outro"}}, {"sushi": {"tem": True, "grupo": "x"}}):
        with pytest.raises(ValueError):
            conferir(ruim)


def test_cupom_lido():
    r = cupom_foto.limpar_cupom({"itens": [
        {"l": "TOMATE KG", "n": "Tomate", "c": True, "q": 1, "u": "kg"}, {"l": "TOMATE KG", "n": "Tomate", "c": True, "q": .5, "u": "kg"},
        {"l": "KEFIR 500", "n": "kefir", "c": True, "q": 1, "u": "un", "g": "leite"}, {"l": "SAB PO", "n": "Sabão em pó", "c": False},
        {"l": "BATAT PALH", "n": "Batata palha", "c": True, "s": False}, "lixo", {}]})
    assert [i["chave"] for i in r["itens"]] == ["tomate", "kefir", "batata-palha"] and r["fora"] == ["Sabão em pó"]
    assert r["itens"][0]["quanto"] == 1500 and r["itens"][1]["novo"] and not r["itens"][2]["certo"]
    assert cupom_foto.limpar_cupom({"itens": "x"}) == {"itens": [], "fora": [], "cortado": False}


def test_marca_do_aplicativo_anterior_continua_valendo():
    antigas = {"ovos": {"tem": False, "em": "2026-03-29"}, "legumes": {"tem": True, "em": "2026-03-29"}, "arroz": {"tem": True, "em": "2026-03-01"}}
    r = consumo.juntar_marcas(antigas, {"ovos": {"tem": True, "em": "2026-03-10", "fins": ["2026-03-05"]}, "arroz": {"tem": False, "em": "2026-03-20"}})
    assert r["ovos"] == {"tem": False, "em": "2026-03-29", "fins": ["2026-03-05"]} and r["arroz"]["tem"] is False and "legumes" not in r


def test_cupom_nao_mostra_preco():
    r = cupom_foto.limpar_cupom({"itens": [{"l": "004 BANANA KG 1,25 KG 7,49", "n": "Banana", "c": True, "q": 1.25, "u": "kg"},
                                {"l": "ARROZ 5KG 1 UN R$ 20,00 20,00 F", "n": "Arroz", "c": True, "q": 1, "u": "un"}]})
    assert [x["linha"] for x in r["itens"]] == ["004 BANANA KG 1,25 KG", "ARROZ 5KG 1 UN"]
    assert [x["quanto"] for x in r["itens"]] == [1250, 5000]
