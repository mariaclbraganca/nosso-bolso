from ia_cuidar import cupom_refeicao, regras


def _cupom(*itens, **mais):
    return {"cupom": {"data": "2026-12-30", "hora": "08:10", "itens": list(itens), **mais}}


def test_o_peso_vem_do_papel_e_o_que_nao_e_comida_fica_de_fora():
    r = cupom_refeicao.limpar(_cupom(
        {"nome": " biscoito  de queijo", "comida": True, "quantidade": 1, "gramas": 140},
        {"nome": "suco de laranja", "comida": True, "quantidade": 2, "gramas": 600, "ml": True},
        {"nome": "detergente", "comida": False, "gramas": 500}))
    assert (r["data"], r["hora"], r["fora"]) == ("2026-12-30", "08:10", ["detergente"])
    assert r["itens"][0] == {"nome": "biscoito de queijo", "quantidade": 1, "gramas": 140, "ml": False, "muito": False}
    assert r["itens"][1]["gramas"] == 600 and r["itens"][1]["ml"] is True


def test_sem_peso_fica_sem_peso_e_saco_grande_vai_marcado():
    r = cupom_refeicao.limpar(_cupom({"nome": "coxinha", "quantidade": True, "gramas": "x"}, {"nome": "arroz", "gramas": 5000}))
    assert [(i["gramas"], i["quantidade"], i["muito"]) for i in r["itens"]] == [(None, 1, False), (5000, 1, True)]


def test_resposta_estranha_nao_quebra():
    r = cupom_refeicao.limpar({"cupom": {"data": "30/12", "hora": "25:99", "itens": ["x", {"nome": ""}, None]}})
    assert r == {"data": "", "hora": "", "itens": [], "fora": []}
    assert cupom_refeicao.limpar({"cupom": {"itens": "x"}})["itens"] == []


def test_prato_continua_prato():
    lido = {"itens": {"arroz": 100}, "outros": []}
    assert cupom_refeicao.limpar(lido) is None and cupom_refeicao.limpar({"cupom": None}) is None
    assert regras.limpar_prato(_cupom({"nome": "x"})) == {"itens": {}, "gramas": {}, "outros": []}


def test_nenhum_preco_sai():
    r = cupom_refeicao.limpar(_cupom({"nome": "pão", "gramas": 50, "preco": 4.62}, total=4.62))
    assert "4.62" not in str(r)
