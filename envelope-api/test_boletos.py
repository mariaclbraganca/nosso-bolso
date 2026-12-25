"""Testes dos avisos de boleto (rodar: python test_boletos.py)."""
from fixos_regras import copias_para_o_mes, eh_fatura, mes_somado, valor_estimado
from ia_financeiro.boletos_regras import (
    conta_do_boleto_novo, conta_do_pagamento, data_no_mes, id_do_aviso, inicio_da_janela, parecida)


def c(id_, mes, dia, valor=100.0, pago=False, nome="Energia"):
    return {"id": id_, "nome": nome, "mes": mes, "vencimento": f"{mes}-{dia:02d}", "valor": valor, "pago": pago}


HOJE = "2026-12-24"


def test_boleto_novo_vai_para_o_proximo_vencimento():
    dez, jan = c("d", "2026-12", 10, pago=True), c("j", "2027-01", 10)
    assert conta_do_boleto_novo([dez, jan], "Energia", HOJE) is jan
    # em aberto e ainda por vencer: é a deste mês
    dez2 = c("d", "2026-12", 28)
    assert conta_do_boleto_novo([dez2, jan], "Energia", HOJE) is dez2
    # vencida em aberto: boleto novo não vence no passado
    assert conta_do_boleto_novo([c("d", "2026-12", 10), jan], "Energia", HOJE) is jan
    assert conta_do_boleto_novo([dez, jan], "Internet", HOJE) is None


def test_pagamento_da_baixa_na_conta_certa():
    dez, jan = c("d", "2026-12", 10), c("j", "2027-01", 10)
    assert conta_do_pagamento([dez, jan], "Energia", 90, HOJE, {}) == (dez, "pagar")
    # boleto de janeiro pago adiantado
    paga = c("d", "2026-12", 10, 480.20, pago=True)
    assert conta_do_pagamento([paga, jan], "Energia", 250.40, HOJE, {"j": 250.40}) == (jan, "pagar")


def test_aviso_que_chega_depois_da_baixa_manual_nao_paga_o_mes_seguinte():
    paga, jan = c("d", "2026-12", 10, 110.50, pago=True), c("j", "2027-01", 10, 110.50)
    assert conta_do_pagamento([paga, jan], "Energia", 110.50, "2026-12-11", {}) == (None, "ja_paga")
    # valor diferente do que foi pago: a pessoa escolhe
    assert conta_do_pagamento([paga, jan], "Energia", 120, "2026-12-11", {}) == (None, "escolher")


def test_duas_em_aberto_sem_valor_igual_pergunta():
    nov, dez = c("n", "2026-11", 10, 50), c("d", "2026-12", 10, 60)
    assert conta_do_pagamento([nov, dez], "Energia", 70, HOJE, {}) == (None, "escolher")
    assert conta_do_pagamento([nov, dez], "Energia", 60, HOJE, {}) == (dez, "pagar")


def test_sugestao_pelo_nome_do_emissor():
    nomes = ["Energia", "Energia", "Internet", "Gás"]
    assert parecida("EXEMPLO DISTRIBUIDORA DE ENERGIA S/A", nomes) == "Energia"
    assert parecida("CLINICA EXEMPLO LTDA", nomes) is None


def test_aviso_repetido_tem_o_mesmo_id_e_janela():
    a = id_do_aviso("f", "novo", "EXEMPLO S/A", 250.40, HOJE)
    assert a == id_do_aviso("f", "novo", "Exemplo  S.A".replace(".", "/"), 250.40, HOJE)
    assert a != id_do_aviso("g", "novo", "EXEMPLO S/A", 250.40, HOJE)
    assert inicio_da_janela("pago", HOJE) == "2026-12-14"


def test_mes_e_dia():
    assert mes_somado("2026-12", 1) == "2027-01" and mes_somado("2027-01", -1) == "2026-12"
    assert data_no_mes("2027-02", 31) == "2027-02-28"


def test_conta_tirada_do_mes_nao_renasce_nem_a_excluida_passa_adiante():
    base = {"valor": 10, "recorrente": True, "dia_vencimento": 5, "mes": "2026-12"}
    ant = [{**base, "nome": "A"}, {**base, "nome": "B"}, {**base, "nome": "C", "deleted_at": "x"}, {**base, "nome": "D", "recorrente": False}]
    jan = [{**base, "nome": "A", "mes": "2027-01", "deleted_at": "x"}]
    assert [n["nome"] for n in copias_para_o_mes(jan, ant, ant, "2027-01", "f")] == ["B"]


def test_consumo_nasce_com_a_media_das_ultimas():
    h = [{"nome": "Energia", "mes": f"2026-{m}", "valor": v} for m, v in ((9, 1000), (10, 500), (11, 520.10), (12, 480.20))]
    h = [{**x, "mes": f"2026-{int(x['mes'][5:]):02d}"} for x in h]
    assert valor_estimado(h[-1], h) == 500.10
    assert valor_estimado({"nome": "Internet", "valor": 110.50, "mes": "2026-12"}, h) == 110.50


def test_fatura_nao_e_conta():
    assert eh_fatura("Fatura Azul") and eh_fatura("Cartão Bia") and not eh_fatura("Condomínio")


if __name__ == "__main__":
    testes = [v for k, v in sorted(globals().items()) if k.startswith("test_")]
    for t in testes:
        t(); print("ok ", t.__name__)
    print(f"{len(testes)} testes passaram")
