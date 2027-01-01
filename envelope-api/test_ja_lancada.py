"""É a mesma compra: liga o aviso ao lançamento, sem criar outro gasto."""
from types import SimpleNamespace as N
from uuid import uuid4

import pytest
from fastapi import HTTPException

from ia_compras import router_ja_lancada as r

T = str(uuid4())


class Col:
    def __init__(self, c): self.c = c
    def find_one(self, f): return self.c if all(self.c.get(k) == v for k, v in f.items()) else None
    def update_one(self, f, m): self.c.update(m["$set"])


class Db:
    """Uma tabela de mentira que respeita os filtros."""
    def __init__(self, t): self.t, self.mudou = t, []
    def table(self, _): self.f, self.m = {}, None; return self
    def select(self, _): return self
    def update(self, m): self.m = m; return self
    def eq(self, k, v): self.f[k] = v; return self
    def is_(self, k, v): self.f[k] = None; return self
    def execute(self):
        ok = all(self.t.get(k) == v for k, v in self.f.items())
        if ok and self.m: self.t.update(self.m); self.mudou.append(self.m)
        return N(data=[dict(self.t)] if ok else [])


def rodar(monkeypatch, compra=None, transacao=None, familia="f"):
    col = Col({"compra_id": "c", "familia_id": "f", "status_integracao": "pendente", "valor_total": 45.07, **(compra or {})})
    db = Db({"id": T, "familia_id": "f", "tipo": "despesa", "valor": 45.0, "origem_ref": None, "deleted_at": None, **(transacao or {})})
    monkeypatch.setattr(r, "get_compras_collection", lambda: col)
    monkeypatch.setattr(r, "get_supabase", lambda: db)
    chamar = lambda: r.ja_lancada("c", r.JaLancada(transacao_id=T), N(familia_id=familia, id="u"))
    return chamar, col, db


def test_corrige_os_centavos_e_liga(monkeypatch):
    chamar, col, db = rodar(monkeypatch)
    assert chamar()["valor_corrigido"] is True
    assert (db.t["valor"], db.t["origem_ref"]) == (45.07, "c")
    assert (col.c["status_integracao"], col.c["transacao_supabase_id"]) == ("confirmado", T)
    assert chamar() == {"transacao_id": T, "valor_corrigido": False}  # dois toques
    assert len(db.mudou) == 1


def test_diferenca_grande_ou_valor_do_cartao_nao_muda(monkeypatch):
    chamar, _, db = rodar(monkeypatch, {"valor_total": 300.0}, {"valor": 100.0})  # 1ª de 3 parcelas
    assert chamar()["valor_corrigido"] is False and db.t["valor"] == 100.0
    chamar, _, db = rodar(monkeypatch, None, {"origem_ref": "outra"})
    chamar()
    assert (db.t["valor"], db.t["origem_ref"]) == (45.0, "outra")


@pytest.mark.parametrize("compra,transacao,familia,codigo", [
    (None, None, "outra", 404),
    (None, {"familia_id": "outra"}, "f", 404),
    (None, {"deleted_at": "2026-01-01"}, "f", 404),
    (None, {"tipo": "receita"}, "f", 404),
    ({"status_integracao": "cancelado"}, None, "f", 400),
])
def test_recusa(monkeypatch, compra, transacao, familia, codigo):
    chamar, _, db = rodar(monkeypatch, compra, transacao, familia)
    with pytest.raises(HTTPException) as e:
        chamar()
    assert e.value.status_code == codigo and not db.mudou
