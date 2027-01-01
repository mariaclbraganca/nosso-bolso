"""Aviso "Recebemos seu pagamento": baixa na fatura de valor igual (sem banco)."""
from unittest.mock import patch

from ia_financeiro import boletos_avisos as av, boletos_contas as bc
from ia_financeiro.boletos_regras import EMISSOR_FATURA, eh_aviso_de_fatura, fatura_paga


def f(id_, valor, pago=False, nome="Fatura Azul", mes="2027-03"):
    return {"id": id_, "nome": nome, "mes": mes, "vencimento": f"{mes}-07", "valor": valor, "pago": pago, "ja_pago": 0.0}


def aviso(valor=1234.56, emissor=EMISSOR_FATURA):
    return {"familia_id": "fam", "usuario_id": "u1", "quem": "Ana", "tipo": "pago", "emissor": emissor, "valor": valor, "dia": "2027-03-01"}


def test_so_o_valor_igual_identifica_a_fatura():
    azul, bia = f("a", 1234.56), f("b", 80.0, nome="Cartão Bia")
    assert fatura_paga([azul, bia], 1234.56) == (azul, "pagar")
    assert fatura_paga([azul, bia], 500) == (None, "escolher")  # adiantou uma parte
    assert fatura_paga([azul, f("c", 1234.56)], 1234.56) == (None, "escolher")
    assert fatura_paga([f("a", 1234.56, pago=True)], 1234.56) == (None, "ja_paga")
    assert fatura_paga([], 10) == (None, "escolher")


def test_aviso_de_fatura_da_baixa_uma_vez_na_conta_de_quem_pagou():
    with patch.object(av, "contas_em_volta", return_value=[f("a", 1234.56)]) as contas, \
            patch.object(av, "dar_baixa", return_value=True) as baixa:
        assert av._decidir(aviso()) == {"status": "aplicado", "conta": "Fatura Azul", "mes": "2027-03"}
    contas.assert_called_once_with("fam", "2027-03", faturas=True)
    fam, conta, valor, usuario, dia, quem = baixa.call_args.args
    assert (fam, conta["id"], valor, usuario, dia, quem) == ("fam", "a", 1234.56, "u1", "2027-03-01", "Ana")


def test_valor_diferente_pergunta_e_fatura_ja_paga_nao_debita_de_novo():
    with patch.object(av, "dar_baixa") as baixa:
        with patch.object(av, "contas_em_volta", return_value=[f("a", 1234.56)]):
            r = av._decidir(aviso(500))
        assert (r["status"], r["motivo"], r["conta_id"]) == ("pendente", "qual_fatura", None)
        with patch.object(av, "contas_em_volta", return_value=[f("a", 1234.56, pago=True)]):
            assert av._decidir(aviso())["status"] == "ja_paga"
    baixa.assert_not_called()


def test_boleto_comum_nao_vira_fatura():
    assert eh_aviso_de_fatura(aviso()) and not eh_aviso_de_fatura(aviso(emissor="EXEMPLO S/A"))
    assert not eh_aviso_de_fatura({**aviso(), "tipo": "novo"})


class _Consulta:
    """Supabase de mentira: devolve as mesmas linhas para qualquer filtro."""
    def __init__(self, linhas):
        self.data = linhas

    def __getattr__(self, _):
        return lambda *a, **k: self


def test_lista_de_contas_separa_as_faturas():
    linhas = [{"id": str(i), "nome": n, "valor": 10, "mes": "2027-03", "dia_vencimento": 7} for i, n in enumerate(["Energia", "Fatura Azul", "Cartão Bia"])]

    class Mongo:
        def find(self, _):
            return [{"_id": "m", "nome": "Dentista", "valor": 5, "vencimento": "2027-03-09"}]

    with patch.object(bc, "get_supabase", return_value=_Consulta(linhas)), patch.object(bc, "garantir_mes"), \
            patch.object(bc, "get_contas_pagar_col", return_value=Mongo()):
        assert [c["nome"] for c in bc.contas_em_volta("fam", "2027-03")] == ["Energia", "Dentista"]
        assert [c["nome"] for c in bc.contas_em_volta("fam", "2027-03", faturas=True)] == ["Fatura Azul", "Cartão Bia"]
