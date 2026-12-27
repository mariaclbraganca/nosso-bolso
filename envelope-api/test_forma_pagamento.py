"""A forma de pagamento escolhida na tela chega à despesa (valores inventados)."""
from uuid import uuid4

import pytest

import ia_compras.router as r
from ia_compras.models_compras import ConfirmarCompraRequest


class Falso:
    """Banco e coleção de mentira: aceitam qualquer encadeamento e guardam o insert."""

    def __init__(self): self.inserido, self.tabela = [], None
    def table(self, nome): self.tabela = nome; return self
    def insert(self, doc): self.inserido.append((self.tabela, doc)); self._ins = True; return self
    def update_one(self, *a, **k): return None
    def __getattr__(self, _): return lambda *a, **k: self

    def execute(self):
        novo, self._ins = self.__dict__.get("_ins"), False
        return type("R", (), {"data": [{"id": "t1"}] if novo else []})()


def lancar(monkeypatch, compra, **k):
    f = Falso()
    monkeypatch.setattr(r, "get_supabase", lambda: f)
    monkeypatch.setattr(r, "get_compras_collection", lambda: f)
    base = {"compra_id": "c1", "supermercado": "Loja", "valor_total": 50.0, "data_compra": "2026-01-10T00:00:00", "itens": []}
    r.integrar_compra({**base, **compra}, "e1", "u1", "f1", **k)
    return next(d for t, d in f.inserido if t == "transacoes")["forma_pagamento"]


def test_escolha_da_tela_vale_para_o_cupom(monkeypatch):
    assert lancar(monkeypatch, {}, forma="credito") == "credito"
    assert lancar(monkeypatch, {"forma_pagamento": "credito"}, forma="pix") == "pix"


def test_escolha_da_tela_vale_mais_que_a_captura(monkeypatch):
    assert lancar(monkeypatch, {"tipo_notificacao": "compra"}, forma="pix") == "pix"


def test_sem_escolha_usa_a_origem_e_depois_o_cupom(monkeypatch):
    assert lancar(monkeypatch, {"tipo_notificacao": "compra"}) == "credito"
    assert lancar(monkeypatch, {"tipo_notificacao": "pix_enviado"}) == "pix"
    assert lancar(monkeypatch, {"fonte": "ifood"}) == "va"
    assert lancar(monkeypatch, {"forma_pagamento": "credito"}) == "credito"


def test_forma_estranha_no_cupom_fica_sem_e_na_tela_da_erro():
    assert r.forma_do_cupom("cheque") is None
    ids = dict(familia_id=uuid4(), usuario_id=uuid4(), envelope_id=uuid4())
    assert ConfirmarCompraRequest(compra_id="c", **ids).forma_pagamento is None
    with pytest.raises(ValueError):
        ConfirmarCompraRequest(compra_id="c", forma_pagamento="cheque", **ids)


def test_pendente_diz_a_forma_ao_app():
    doc = {"compra_id": "c", "supermercado": "L", "valor_total": 1.0, "data_compra": "2026-01-10"}
    assert r._doc_to_compra({**doc, "tipo_notificacao": "pix_enviado"}).forma_pagamento == "pix"
    assert r._doc_to_compra(doc).forma_pagamento is None
