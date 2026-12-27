"""O cartão escolhido na tela chega à despesa e às parcelas (valores inventados)."""
from uuid import uuid4

import pytest
from fastapi import HTTPException

import ia_compras.router as r
from ia_compras.models_compras import ConfirmarCompraRequest, IngestaoExtraidaRequest

MEU = str(uuid4())


class Banco:
    """Só o cartão MEU é da família f1."""

    def __init__(self): self.inseridos = []
    def table(self, nome): self.t, self.filtro, self.ins = nome, {}, None; return self
    def insert(self, doc): self.ins = doc; self.inseridos.append((self.t, doc)); return self
    def eq(self, k, v): self.filtro[k] = v; return self
    def update_one(self, *a, **k): return None
    def __getattr__(self, _): return lambda *a, **k: self

    def execute(self):
        if self.ins:
            dados = [{"id": "novo"}]
        else:
            meu = self.t == "cartoes" and self.filtro == {"id": MEU, "familia_id": "f1"}
            dados = [{"id": MEU}] if meu else []
        return type("R", (), {"data": dados})()


@pytest.fixture
def banco(monkeypatch):
    b = Banco()
    monkeypatch.setattr(r, "get_supabase", lambda: b)
    monkeypatch.setattr(r, "get_compras_collection", lambda: b)
    monkeypatch.setattr("parcelas_cartao.vincular", lambda *a: None)
    return b


COMPRA = {"compra_id": "c1", "supermercado": "Loja", "valor_total": 90.0, "data_compra": "2026-01-10T00:00:00", "itens": []}


def linha(b, tabela): return next(d for t, d in b.inseridos if t == tabela)


def test_cartao_vai_para_a_despesa(banco):
    r.integrar_compra(COMPRA, "e1", "u1", "f1", forma="credito", cartao_id=MEU)
    assert linha(banco, "transacoes")["cartao_id"] == MEU


def test_sem_cartao_ou_no_pix_a_coluna_nao_vai(banco):
    r.integrar_compra(COMPRA, "e1", "u1", "f1", forma="credito")
    r.integrar_compra(COMPRA, "e1", "u1", "f1", forma="pix", cartao_id=MEU)
    assert all("cartao_id" not in d for t, d in banco.inseridos if t == "transacoes")


def test_cartao_de_outra_familia_nao_lanca_nada(banco):
    with pytest.raises(HTTPException) as e:
        r.integrar_compra(COMPRA, "e1", "u1", "f1", forma="credito", cartao_id=str(uuid4()))
    assert e.value.status_code == 404 and banco.inseridos == []


def test_segunda_parcela_segue_o_ciclo_do_cartao(banco):
    r.integrar_compra(COMPRA, "e1", "u1", "f1", parcelas=3, forma="credito", cartao_id=MEU, mes_parcela2="2026-04")
    c = linha(banco, "cartao_compromissos")
    assert (c["mes_fatura"], c["valor"]) == ("2026-04", 30.0)


def test_pedidos_novos_e_antigos():
    ids = dict(familia_id=uuid4(), usuario_id=uuid4(), envelope_id=uuid4())
    assert ConfirmarCompraRequest(compra_id="c", **ids).cartao_id is None
    with pytest.raises(ValueError):
        ConfirmarCompraRequest(compra_id="c", mes_fatura_parcela2="2026-13", **ids)
    foto = IngestaoExtraidaRequest(familia_id=uuid4(), data_compra="2026-01-10", valor_total=5, itens=[])
    assert foto.qr_code_url == ""
