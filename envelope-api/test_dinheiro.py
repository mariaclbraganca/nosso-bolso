"""Dinheiro vivo: a forma chega ao banco, que não mexe no saldo (valores inventados)."""
from datetime import date
from types import SimpleNamespace
from uuid import uuid4

import pytest

import routes.transacoes as rota
from ia_compras.forma_pagamento import forma_do_cupom, validar_forma
from models import ReceitaCreate, TransacaoUpdate


class Banco:
    def __init__(self): self.dados = None
    def table(self, _): return self
    def insert(self, d): self.dados = d; return self
    def execute(self): return SimpleNamespace(data=[{"id": "t1", **self.dados}])


def receber(monkeypatch, **k):
    b = Banco()
    monkeypatch.setattr(rota, "get_supabase", lambda: b)
    monkeypatch.setattr(rota, "assert_mesma_familia", lambda u, f: str(f))
    monkeypatch.setattr(rota, "assert_mesmo_usuario", lambda u, i: str(i))
    rota.registrar_receita(ReceitaCreate(valor=30, usuario_id=uuid4(), familia_id=uuid4(), data=date(2026, 3, 10), **k), user=None)
    return b.dados


def test_receita_em_dinheiro_guarda_a_forma(monkeypatch):
    d = receber(monkeypatch, forma_pagamento="dinheiro")
    assert (d["tipo"], d["forma_pagamento"], d["envelope_id"]) == ("receita", "dinheiro", None)


def test_app_antigo_sem_a_forma_segue_igual(monkeypatch):
    assert receber(monkeypatch)["forma_pagamento"] is None


def test_receita_so_aceita_conta_ou_dinheiro():
    with pytest.raises(ValueError):
        ReceitaCreate(valor=1, usuario_id=uuid4(), familia_id=uuid4(), forma_pagamento="credito")


def test_lancamento_pode_ser_corrigido_para_dinheiro():
    assert TransacaoUpdate(forma_pagamento="dinheiro").forma_pagamento == "dinheiro"
    assert validar_forma("dinheiro") == "dinheiro"


def test_cupom_que_diz_dinheiro_pergunta_antes():
    assert forma_do_cupom("dinheiro") is None
    assert forma_do_cupom("pix") == "pix"
