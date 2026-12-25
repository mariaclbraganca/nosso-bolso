"""
Regras das contas mensais (gastos_fixos): quais passam para o mês seguinte e
com que valor. Conta tirada de um mês fica marcada (deleted_at) e não renasce
nele; as de consumo (energia, água, gás) nascem com a média das últimas contas.
"""
import unicodedata

CONSUMO = {"energia", "luz", "agua", "gas"}


def sem_acento(nome) -> str:
    texto = unicodedata.normalize("NFKD", str(nome or "")).encode("ascii", "ignore").decode()
    return " ".join(texto.lower().split())


def mes_somado(mes: str, n: int) -> str:
    total = int(mes[:4]) * 12 + int(mes[5:7]) - 1 + n
    return f"{total // 12}-{total % 12 + 1:02d}"


def eh_fatura(nome) -> bool:
    """Fatura de cartão lançada como conta ("Fatura Aruã", "Cartão Alanna")."""
    return sem_acento(nome).startswith(("fatura", "cartao "))


def valor_estimado(conta: dict, historico: list) -> float:
    """Conta de consumo: média das 3 últimas. As outras repetem o valor."""
    if sem_acento(conta["nome"]) not in CONSUMO:
        return float(conta["valor"])
    ultimas = sorted((h for h in historico if h["nome"] == conta["nome"]), key=lambda h: h["mes"])[-3:]
    valores = [float(h["valor"]) for h in ultimas] or [float(conta["valor"])]
    return round(sum(valores) / len(valores), 2)


def copias_para_o_mes(do_mes: list, anteriores: list, historico: list, mes: str, familia_id: str) -> list:
    """Recorrentes do mês anterior que ainda não existem em [mes].
    do_mes inclui as tiradas do mês (elas não voltam)."""
    ja = {f["nome"] for f in do_mes}
    return [{
        "nome": f["nome"], "valor": valor_estimado(f, historico), "mes": mes, "familia_id": familia_id,
        "recorrente": True, "pago": False, "dia_vencimento": f.get("dia_vencimento"),
    } for f in anteriores if f.get("recorrente") and not f.get("deleted_at") and f["nome"] not in ja]


def garantir_mes(db, familia_id: str, mes: str) -> list:
    """Cria as recorrentes que faltam no mês e devolve as contas ativas dele."""
    def buscar(ini, fim):
        return (db.table("gastos_fixos").select("*").eq("familia_id", familia_id)
                .gte("mes", ini).lte("mes", fim).order("dia_vencimento").execute().data)

    linhas = buscar(mes_somado(mes, -3), mes)
    antes = [f for f in linhas if f["mes"] < mes and not f.get("deleted_at")]
    novas = copias_para_o_mes([f for f in linhas if f["mes"] == mes],
                              [f for f in antes if f["mes"] == mes_somado(mes, -1)], antes, mes, familia_id)
    if novas:
        db.table("gastos_fixos").insert(novas).execute()
        linhas = buscar(mes, mes)
    return [f for f in linhas if f["mes"] == mes and not f.get("deleted_at")]
