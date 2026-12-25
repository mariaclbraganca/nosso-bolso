"""Parcelas futuras seguem a compra (rodar: python test_parcelas_acompanham.py)."""
from parcelas_acompanham import mes_da_fatura, meses_entre, mudancas_do_compromisso, nome_da_compra

COMP = {"valor": 300, "mes_fatura": "2027-02", "parcela_atual": 2, "total_parcelas": 6}
COMPRA = {"valor": 300, "descricao": "Geladeira · 1/6", "data": "2026-12-10"}
fatura = lambda t: mes_da_fatura(t["data"])


def test_nome_sem_o_numero_da_parcela():
    assert nome_da_compra("Geladeira · 1/6") == "Geladeira"
    assert nome_da_compra("Curso 1/2 período") == "Curso 1/2 período"
    assert nome_da_compra(None) == "Compra parcelada"


def test_mes_da_fatura():
    assert mes_da_fatura("2026-12-10") == "2027-01"
    assert mes_da_fatura("2026-12-30") == "2027-02"  # no fechamento já vai para a próxima
    assert mes_da_fatura("2026-12-06", 7, 14) == "2026-12"
    assert mes_da_fatura("2026-12-07", 7, 14) == "2027-01"
    assert mes_da_fatura("2027-02-28") == "2027-04"  # fevereiro fecha no último dia
    assert meses_entre("2026-12", "2027-02") == 2


def test_so_muda_o_que_mudou():
    assert mudancas_do_compromisso(COMPRA, dict(COMPRA), COMP, fatura) == {}
    assert mudancas_do_compromisso(COMPRA, {**COMPRA, "valor": 250.5}, COMP, fatura) == {"valor": 250.5}
    assert mudancas_do_compromisso(COMPRA, {**COMPRA, "descricao": "Fogão · 1/6"}, COMP, fatura) == {"descricao": "Fogão"}


def test_data_em_outra_fatura_leva_as_parcelas():
    assert mudancas_do_compromisso(COMPRA, {**COMPRA, "data": "2026-12-28"}, COMP, fatura) == {}
    assert mudancas_do_compromisso(COMPRA, {**COMPRA, "data": "2026-11-10"}, COMP, fatura) == {"mes_fatura": "2027-01"}


if __name__ == "__main__":
    for n, f in list(globals().items()):
        if n.startswith("test_"):
            f()
            print("ok", n)
