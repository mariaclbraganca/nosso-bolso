from datetime import date

import pytest
from fastapi import HTTPException

from auth import AuthUser
from ia_cuidar import afazeres as r
from ia_cuidar import router_afazeres as rota

CASA, HOJE = {"u1", "u2", "u3"}, date(2030, 5, 20)
K = "afazer-0001"


def _novo(**x):
    return {"chave": K, "texto": "Regar as plantas", "dia": "2030-05-20", "quem": ["u1"], "imp": False, **x}


def test_guardar_um_ou_varios():
    ok = r.validar_lista({"itens": [_novo(texto="  Comprar \n pão "), _novo(chave="afazer-0002", dia="", quem=["u2", "u2"])]}, CASA, "u1")
    assert ok[0]["texto"] == "Comprar pão" and ok[1]["quem"] == ["u1", "u2"] and ok[1]["dia"] == ""
    for ruim in ({}, {"itens": []}, {"itens": [_novo()] * 51}, {"itens": [_novo(texto=" ")]}, {"itens": [_novo(quem=["de-fora"])]}, {"itens": [_novo(imp=1)]},
                 {"itens": [_novo(dia="20/05/2030")]}, {"itens": [_novo(chave="a.b")]}, {"itens": [_novo(de="u2")]}, {"itens": ["x"]}):
        with pytest.raises(ValueError):
            r.validar_lista(ruim, CASA, "u1")


def test_mudanca_de_estado():
    base = {"st": "f", "dia": "2030-05-20", "em": "2030-05-20", "imp": True}
    assert r.validar_mudanca(base, HOJE) == base
    for ruim in ({**base, "em": ""}, {**base, "em": "2030-05-21"}, {**base, "st": "z"}, {**base, "st": ["f"]}, {"st": "f"}, {**base, "quem": []}):
        with pytest.raises(ValueError):
            r.validar_mudanca(ruim, HOJE)


def test_quem_pode_o_que():
    doc = {"de": "u1", "quem": ["u1", "u2", "u3"], "ok": ["u2"], "st": "a"}
    assert all(r.pode_mudar(doc, "u1", s) for s in "aflx")
    assert r.pode_mudar(doc, "u2", "f") and not r.pode_mudar(doc, "u2", "x") and not r.pode_mudar(doc, "u2", "l")
    assert not r.pode_mudar(doc, "u3", "f")  # ainda não respondeu
    assert not r.pode_mudar({**doc, "st": "x"}, "u2", "a")


def test_responder_convite_e_desfazer():
    doc = {"de": "u1", "quem": ["u1", "u2"], "ok": [], "nao": []}
    assert r.resposta(doc, "u2", True) == {"quem": ["u1", "u2"], "ok": ["u2"], "nao": []}
    nao = r.resposta(doc, "u2", False)
    assert nao == {"quem": ["u1"], "ok": [], "nao": ["u2"]}
    assert r.resposta({**doc, **nao}, "u2", None) == {"quem": ["u1", "u2"], "ok": [], "nao": []}
    for quem in ("u1", "u3"):
        with pytest.raises(ValueError):
            r.resposta(doc, quem, True)
    assert r.reeditado({"ok": ["u2", "u3"], "nao": ["u4"]}, {"quem": ["u1", "u2", "u4"]}) == {"ok": ["u2"], "nao": []}


class _Col:
    """Um banco de mentira com um afazer só."""

    def __init__(self, doc):
        self.doc, self.gravou, self.filtro = doc, [], None

    def find_one(self, f):
        return self.doc if self.doc["familia_id"] == f["familia_id"] and self.doc["chave"] == f["chave"] else None

    def find(self, f, *_):
        self.filtro = f
        return [self.doc]

    def update_one(self, f, u):
        self.gravou.append(u["$set"])

    def distinct(self, *_):
        return ["2028-01-02"]

    def count_documents(self, f):
        self.soma = f
        return 7

    def bulk_write(self, l):
        self.gravou += l

    def delete_many(self, f):
        self.limpou = f


@pytest.fixture
def col(monkeypatch):
    c = _Col({"_id": 1, "familia_id": "f1", "de": "u1", "st": "a", "em": "", "ok": [], "nao": [], **_novo(quem=["u1", "u2"])})
    monkeypatch.setattr(rota, "afazeres_col", lambda: c)
    monkeypatch.setattr(rota, "moradores", lambda u: {"u1": "Ana", "u2": "Léo", "u3": "Bia"})
    return c


def _user(i, f="f1"):
    return AuthUser(id=i, familia_id=f, **{k: "" for k in AuthUser.__annotations__ if k not in ("id", "familia_id")})


def test_cada_pessoa_so_mexe_no_que_e_dela(col):
    feito = {"st": "f", "dia": "2026-01-01", "em": "2026-01-01", "imp": False}
    for quem, codigo in ((_user("u3"), 404), (_user("u1", "f2"), 404), (_user("u2"), 403)):
        with pytest.raises(HTTPException) as e:
            rota.mudar(K, feito, quem)
        assert e.value.status_code == codigo
    assert col.gravou == []
    rota.responder(K, {"sim": True}, _user("u2"))
    col.doc["ok"] = ["u2"]
    rota.mudar(K, feito, _user("u2"))
    assert col.gravou[-1] == feito
    with pytest.raises(HTTPException):
        rota.guardar({"itens": [_novo(texto="Outro")]}, _user("u2"))
    rota.guardar({"itens": [_novo(texto="Outro")]}, _user("u1"))
    assert col.limpou["de"] == "u1" and col.limpou["st"] == "x"


def test_ler_pede_so_os_meus_e_soma_sem_contar_o_que_e(col):
    x = rota.ler(_user("u1"))
    assert col.filtro["quem"] == "u1" and col.filtro["familia_id"] == "f1"
    assert x["outros_no_mes"] == 7 and col.soma["quem"] == {"$ne": "u1"}
    assert set(x["itens"][0]) == {"chave", "texto", "dia", "quem", "de", "ok", "nao", "imp", "st", "em"} and x["dias_antes"] == ["2028-01-02"]


def test_rotas_exigem_login():
    from fastapi.testclient import TestClient
    from main import app
    c = TestClient(app)
    assert c.get("/api/v1/cuidar/afazeres").status_code in (401, 403)
    assert c.patch(f"/api/v1/cuidar/afazeres/{K}", json={}).status_code in (401, 403)
