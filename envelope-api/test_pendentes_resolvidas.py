"""Pendência já lançada some para todos, sem esconder compra de verdade."""
from types import SimpleNamespace as N

from ia_compras.pendentes_resolvidas import tirar_resolvidas


class Col:
    def __init__(self, docs): self.docs = docs
    def find(self, f):
        return [d for d in self.docs if d.get("qr_code_url") in f["qr_code_url"]["$in"]
                and d["status_integracao"] in f["status_integracao"]["$in"]]
    def update_one(self, f, m):
        for d in self.docs:
            if all(d.get(k) == v for k, v in f.items()):
                return d.update(m["$set"])


class Db:
    def __init__(self, linhas, perdeu=False): self.linhas, self.perdeu, self.filtros = linhas, perdeu, []
    def table(self, _): self.m, self.f = None, {}; return self
    def select(self, _): return self
    def update(self, m): self.m = m; return self
    def eq(self, k, v): self.f[k] = v; return self
    def is_(self, k, v): self.f[k] = None; return self
    def gte(self, *_): return self
    def execute(self):
        self.filtros.append(self.f)
        if self.m and self.perdeu: return N(data=[])
        achadas = [t for t in self.linhas if all(t.get(k) == v for k, v in self.f.items())]
        if self.m: [t.update(self.m) for t in achadas]
        return N(data=[dict(t) for t in achadas])


def aviso(i="a", hora="2026-03-10T14:10:00", valor=6.2, loja="Passe*abc123", **k):
    return {"compra_id": i, "familia_id": "f", "status_integracao": "pendente", "valor_total": valor, "supermercado": loja,
            "data_compra": hora[:10] + "T00:00:00", "notificado_em": hora, "tipo_notificacao": "compra", "created_at": hora, **k}


def digitada(i="t", criada="2026-03-10T17:20:12.96+00:00", valor=6.2, nome="Onibus", data="2026-03-10", **k):
    return {"id": i, "familia_id": "f", "tipo": "despesa", "deleted_at": None, "valor": valor, "data": data, "descricao": nome,
            "forma_pagamento": "credito", "origem_ref": None, "created_at": criada, **k}


def sobra(avisos, lancadas, **k):
    db = Db(lancadas, **k)
    return [p["compra_id"] for p in tirar_resolvidas(db, Col(avisos), "f", list(avisos))], db


def test_digitada_logo_depois_some_e_fica_ligada():
    a, t = aviso(), digitada()
    assert sobra([a], [t])[0] == []
    assert (a["status_integracao"], a["transacao_supabase_id"], t["origem_ref"]) == ("confirmado", "t", "a")


def test_duas_iguais_com_uma_digitada_deixa_uma():
    ids, _ = sobra([aviso("a"), aviso("b", "2026-03-10T14:13:00")], [digitada()])
    assert len(ids) == 1


def test_nome_da_loja_vale_ate_o_dia_seguinte():
    a = aviso(hora="2026-03-30T16:00:00", valor=7.7, loja="Cursolandia Inc.")
    t = digitada(criada="2026-03-31T03:10:00+00:00", valor=7.7, nome="Curso Cursolândia Pintura", data="2026-03-31")
    assert sobra([a], [t])[0] == []


def test_na_duvida_continua_pendente():
    for t in [
        digitada(criada="2026-03-10T20:00:00+00:00"),                              # horas depois, sem o nome
        digitada(criada="2026-03-09T17:20:00+00:00", nome="Passe*abc123", data="2026-03-09"),  # a de ontem
        digitada(valor=6.0), digitada(forma_pagamento="pix"), digitada(origem_ref="outro"),
        digitada(deleted_at="x"), digitada(tipo="receita"), digitada(familia_id="outra"),
    ]:
        assert sobra([aviso()], [t])[0] == ["a"], t


def test_mesmo_cupom_lido_de_novo_fica_um():
    c = lambda i, criada, st="pendente": {"compra_id": i, "familia_id": "f", "status_integracao": st, "qr_code_url": "nota1",
                                          "created_at": criada, "valor_total": 41.5, "data_compra": "2026-03-30"}
    todos = [c("1", "2026-03-30T11:34", "confirmado"), c("2", "2026-03-30T11:35"), c("3", "2026-03-30T11:36")]
    assert tirar_resolvidas(Db([]), Col(todos), "f", todos[1:]) == []
    soltos = [c("2", "2026-03-30T11:35"), c("3", "2026-03-30T11:36")]
    assert [p["compra_id"] for p in tirar_resolvidas(Db([]), Col(soltos), "f", list(soltos))] == ["2"]
    descartado = [c("1", "2026-03-30T11:34", "cancelado"), c("2", "2026-03-30T11:35")]
    assert len(tirar_resolvidas(Db([]), Col(descartado), "f", descartado[1:])) == 1


def test_falha_e_corrida_nao_escondem_nada():
    assert tirar_resolvidas(None, Col([]), "f", [aviso()])[0]["compra_id"] == "a"
    assert sobra([aviso()], [digitada()], perdeu=True)[0] == ["a"]


def test_toda_consulta_filtra_a_familia():
    assert all(f.get("familia_id") == "f" for f in sobra([aviso()], [digitada()])[1].filtros)
