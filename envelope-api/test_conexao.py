"""O servidor caía por falta de memória: um cliente novo do banco a cada pedido."""
import pathlib
from concurrent.futures import ThreadPoolExecutor

import database
from ia_compras.agente_extrator import _validar_grounding


def _ambiente(monkeypatch, chave):
    monkeypatch.setenv("SUPABASE_URL", "https://teste.supabase.co")
    monkeypatch.setenv("SUPABASE_KEY", chave)
    monkeypatch.setattr(database, "_clientes", {})


def test_todos_os_pedidos_usam_a_mesma_conexao(monkeypatch):
    _ambiente(monkeypatch, "aaa.bbb.ccc")
    with ThreadPoolExecutor(10) as grupo:
        clientes = list(grupo.map(lambda _: database.get_supabase(), range(50)))
    assert len({id(c) for c in clientes}) == 1
    # banco e login também dividem as mesmas conexões
    assert clientes[0].postgrest.session is clientes[0].options.httpx_client


def test_chave_nova_ganha_cliente_novo(monkeypatch):
    _ambiente(monkeypatch, "aaa.bbb.ccc")
    antes = database.get_supabase()
    monkeypatch.setenv("SUPABASE_KEY", "ddd.eee.fff")
    assert database.get_supabase() is not antes


def test_uma_consulta_nao_muda_a_proxima(monkeypatch):
    _ambiente(monkeypatch, "aaa.bbb.ccc")
    db = database.get_supabase()
    antes = dict(db.postgrest.headers)
    db.table("x").select("id", count="exact").eq("a", 1).maybe_single()
    assert dict(db.postgrest.headers) == antes


def test_nada_carrega_a_biblioteca_pesada():
    raiz = pathlib.Path(__file__).parent
    arquivos = [raiz / "requirements.txt", *(p for p in raiz.rglob("*.py") if not p.name.startswith("test_"))]
    assert not [p.name for p in arquivos if "langextract" in p.read_text(encoding="utf-8").lower()]


def test_item_que_nao_esta_na_nota_sai():
    lido = _validar_grounding({"itens": [{"nome_original": "ARROZ TIPO 1"}, {"nome_original": "CAVIAR"}]}, "arroz tipo 1 5kg")
    assert [i["nome_original"] for i in lido["itens"]] == ["ARROZ TIPO 1"]
