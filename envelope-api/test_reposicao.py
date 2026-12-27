from datetime import date

import pytest

from ia_cuidar import reposicao as r


def _c(dia, *itens):
    return {"data_compra": dia, "itens": [{"nome_original": n, "quantidade": q, "unidade": "un", "valor_total_item": v} for n, q, v in itens]}


@pytest.mark.parametrize("nome, chave, q", [
    ("CREME DENTAL MARCA 90G MENTA", "creme-dental", 1), ("Cr Dent Xyz m Impact", "creme-dental", 1),
    ("PAPEL HIG MARCA 20MT FD 12 ROLOS NEUTRO", "papel-higienico", 12), ("PAPEL HIGIENICO MARCA", "papel-higienico", None),
    ("SAB MARCA BR 80G AMORA", "sabonete", 1), ("SAB BARRA MARCA 85G", "sabonete", 1), ("SABAO BARRA MARCA 800GR", "sabao-em-barra", 800),
    ("SABAO LIQ MARCA GL 5L ROSA", "sabao-liquido", 5000), ("SABAO EM PO MARCA 1,6KG", "sabao-em-po", 1600),
    ("DETERGENTE MARCA FR 500ML NEUTRO", "detergente", 500), ("AGUA SANITARIA MARCA FR 2L", "agua-sanitaria", 2000),
    ("RACAO MARCA ADULTO 15KG", "racao", 15000), ("AP BARBEAR MARCA C/1UN", "barbeador", 1), ("HASTES FLEXIVEIS MARCA 75UND", "hastes-flexiveis", 1),
    ("MASC HIDRAT MARCA 1kg", "creme-de-cabelo", 1000), ("DESOD CREME MARCA 50GR", "desodorante", 1), ("ESPONJA MARCA LV4PG3", "esponja", 1),
])
def test_reconhece_o_nome_do_cupom(nome, chave, q):
    assert r.achar(nome) == chave
    assert r.quanto_veio(chave, [nome], 1) == q


def test_comida_nao_entra():
    for n in ("ARROZ TIPO 1 5KG", "BATATA FRITA 62GR", "LEITE COND 395G", "CARVAO 3KG", "COOKIES CHOC", "AGUA MINERAL 1,5L", "FOLHAGENS HIDRO", None, ""):
        assert r.achar(n) is None, n


def test_junta_o_mesmo_dia_e_respeita_as_marcas():
    compras = [_c("2026-03-01", ("SABONETE X 80G", 2, 4.0), ("SAB Y 80G", 1, 2.5)), _c("2026-02-01", ("SABONETE X 80G", 1, 2.0)), _c("2026-09-01", ("SABONETE X 80G", 1, 2.0)),
               _c("2026-02-01", ("ESPONJA", 1, 5.0))]
    l = r.montar(compras, {"esponja": {"fora": True}, "vela": {"nome": "Vela", "dura": 30, "em": "2026-02-02", "compras": ["2026-02-02"]}}, date(2026, 3, 10))
    assert [p["chave"] for p in l] == ["sabonete", "vela"]
    assert l[0]["compras"] == [{"em": "2026-02-01", "quanto": 1, "valor": 2.0}, {"em": "2026-03-01", "quanto": 3, "valor": 6.5}]


def test_marca():
    assert r.validar_marca("racao", {"dura": 0, "em": "2026-01-02", "lista": False}) == {"dura": 0, "em": "2026-01-02"}
    assert r.validar_marca("vela", {"nome": " Vela ", "lista": True}) == {"nome": "Vela", "lista": True}
    for chave, m in (("$x", {}), ("a.b", {}), ("racao", {"x": 1}), ("racao", {"dura": -1}), ("racao", {"dura": True}), ("racao", {"em": "ontem"}), ("racao", {"em": {"$gt": ""}}),
                     ("vela", {"lista": True}), ("racao", {"compras": ["2026-02-30"]}), ("racao", {"compras": "2026-02-01"}), ("racao", {"lista": 1}), ("racao", [])):
        with pytest.raises(ValueError):
            r.validar_marca(chave, m)


def test_rotas_exigem_login():
    from fastapi.testclient import TestClient
    from main import app
    c = TestClient(app)
    assert c.get("/api/v1/compras/reposicao").status_code in (401, 403)
    assert c.put("/api/v1/compras/reposicao/racao", json={}).status_code in (401, 403)
