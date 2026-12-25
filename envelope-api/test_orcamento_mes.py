"""Testes do orçado por mês (rodar: python test_orcamento_mes.py)."""
from orcamento_mes import linhas_da_categoria, montar_a_partir, orcado_efetivo

ENVS = [{"id": "a", "valor_planejado": 500}, {"id": "b", "valor_planejado": 100}, {"id": "c", "valor_planejado": 0}]


def test_mes_sem_linhas_herda_do_envelope():
    r = {i["envelope_id"]: (i["valor_planejado"], i["fonte"]) for i in orcado_efetivo(ENVS, [])}
    assert r == {"a": (500, "herdado"), "b": (100, "herdado"), "c": (0, "herdado")}


def test_valor_do_mes_vence_o_do_envelope():
    r = {i["envelope_id"]: i["valor_planejado"] for i in orcado_efetivo(ENVS, [{"envelope_id": "a", "valor_planejado": 450}])}
    assert r["a"] == 450 and r["b"] == 100


def test_montar_copia_o_efetivo_do_mes_anterior():
    novas = montar_a_partir(ENVS, [{"envelope_id": "a", "valor_planejado": 450}], "2026-11", "fam")
    assert {n["envelope_id"]: n["valor_planejado"] for n in novas} == {"a": 450, "b": 100, "c": 0}
    assert all(n["mes"] == "2026-11" and n["familia_id"] == "fam" for n in novas)


def _aplicar(orcado, linhas):
    return {**orcado, **{l["envelope_id"]: l["valor_planejado"] for l in linhas}}


def test_categoria_nova_de_outra_mantem_o_total():
    antes = {"a": 500.0, "b": 100.0}
    depois = _aplicar(antes, linhas_da_categoria(antes, "novo", 300, 300, "a"))
    assert depois == {"a": 200, "b": 100, "novo": 300} and sum(depois.values()) == sum(antes.values())


def test_categoria_nova_sem_cobertura_nao_aumenta_o_total():
    antes = {"a": 500.0}
    assert sum(_aplicar(antes, linhas_da_categoria(antes, "novo", 500, 0, None)).values()) == 500


def test_categoria_nova_recusa_mais_do_que_a_origem_tem():
    for coberto, de in ((150, "b"), (50, "novo"), (50, "x"), (301, None)):
        try:
            linhas_da_categoria({"b": 100.0}, "novo", 300, coberto, de)
        except ValueError:
            continue
        raise AssertionError((coberto, de))


def test_estimativa_acompanha_o_orcado():
    r = orcado_efetivo(ENVS, [], {"a": 700})
    assert r[0]["estimativa"] == 700 and "estimativa" not in r[1]


if __name__ == "__main__":
    testes = [v for k, v in sorted(globals().items()) if k.startswith("test_")]
    for t in testes:
        t(); print("ok ", t.__name__)
    print(f"{len(testes)} testes passaram")
