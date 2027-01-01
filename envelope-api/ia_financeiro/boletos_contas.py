"""
Contas a pagar da família numa forma só (mensais do Supabase e boletos do
MongoDB), e as três mudanças que um aviso de boleto pode fazer nelas:
trocar o valor, criar a conta ou dar baixa.
"""
from datetime import datetime, timezone

from bson import ObjectId

from database import get_supabase
from fixos_regras import eh_fatura, garantir_mes, mes_somado
from ia_financeiro.boleto_transacao import lancar_pagamento
from ia_financeiro.boletos_regras import data_no_mes
from ia_financeiro.contas_detalhe import guardar
from ia_financeiro.mongo_client_financeiro import get_contas_pagar_col


def _do_fixo(f: dict) -> dict:
    return {"origem": "fixo", "id": f["id"], "nome": f["nome"], "valor": float(f["valor"]), "mes": f["mes"],
            "pago": bool(f.get("pago")), "vencimento": data_no_mes(f["mes"], f.get("dia_vencimento")),
            "ja_pago": float(f.get("valor_pago") or 0)}


def _do_boleto(d: dict) -> dict:
    venc = str(d["vencimento"])[:10]
    return {"origem": "boleto", "id": str(d["_id"]), "nome": d["nome"], "valor": float(d["valor"]),
            "mes": venc[:7], "pago": bool(d.get("pago")), "vencimento": venc, "ja_pago": 0.0}


def contas_em_volta(familia_id: str, mes: str, faturas: bool = False) -> list:
    """Contas do mês anterior, deste e do seguinte: sem as faturas de cartão, ou só elas."""
    db, ini, fim = get_supabase(), mes_somado(mes, -1), mes_somado(mes, 1)
    for m in (mes, fim):
        if m >= datetime.now().strftime("%Y-%m"):  # nunca cria conta em mês passado
            garantir_mes(db, familia_id, m)
    fixos = (db.table("gastos_fixos").select("*").eq("familia_id", familia_id).gte("mes", ini).lte("mes", fim)
             .is_("deleted_at", "null").execute().data)
    boletos = get_contas_pagar_col().find({"familia_id": familia_id,
                                           "vencimento": {"$gte": ini, "$lte": fim + "-31"}})
    return ([_do_fixo(f) for f in fixos if eh_fatura(f["nome"]) == faturas]
            + [_do_boleto(d) for d in boletos if not faturas or eh_fatura(d["nome"])])


def criar(familia_id: str, nome: str, valor: float, vencimento: str, recorrente: bool = False) -> dict:
    return _do_fixo(get_supabase().table("gastos_fixos").insert({
        "familia_id": familia_id, "nome": nome, "valor": round(valor, 2), "mes": vencimento[:7],
        "dia_vencimento": int(vencimento[8:10]), "recorrente": recorrente, "pago": False,
    }).execute().data[0])


def aplicar_boleto(familia_id: str, conta: dict, aviso: dict, vencimento: str = None) -> None:
    """O valor do boleto entra na conta que já existe; o planejado fica ao lado."""
    venc = vencimento or conta["vencimento"]
    if conta["origem"] == "fixo":
        (get_supabase().table("gastos_fixos")
         .update({"valor": aviso["valor"], "dia_vencimento": int(venc[8:10])})
         .eq("id", conta["id"]).eq("familia_id", familia_id).execute())
    else:
        get_contas_pagar_col().update_one({"_id": ObjectId(conta["id"]), "familia_id": familia_id},
                                          {"$set": {"valor": aviso["valor"], "vencimento": venc}})
    guardar(familia_id, conta["id"], planejado=conta["valor"], boleto={
        "valor": aviso["valor"], "emissor": aviso["emissor"], "vencimento": venc, "quem": aviso["quem"]})


def dar_baixa(familia_id: str, conta: dict, valor: float, usuario_id: str, dia: str, quem: str) -> bool:
    """Marca paga e lança a despesa_fixa (o trigger debita). False = já estava paga.
    A marca vem antes e só vale para conta em aberto: dois avisos não debitam 2x."""
    total = round(conta["ja_pago"] + valor, 2)
    if conta["origem"] == "fixo":
        tabela = lambda: get_supabase().table("gastos_fixos")  # noqa: E731
        marcada = (tabela().update({"pago": True, "valor": total,
                                    **({"valor_pago": total} if conta["ja_pago"] else {})})
                   .eq("id", conta["id"]).eq("familia_id", familia_id).eq("pago", False).execute().data)
        if not marcada:
            return False
        try:
            get_supabase().table("transacoes").insert({
                "familia_id": familia_id, "usuario_id": usuario_id, "tipo": "despesa_fixa",
                "valor": round(valor, 2), "data": dia, "fixo_id": conta["id"],
                "descricao": f"{conta['nome']} (fixo {conta['mes']})",
            }).execute()
        except Exception:
            tabela().update({"pago": False, "valor": conta["valor"],
                             **({"valor_pago": conta["ja_pago"]} if conta["ja_pago"] else {})}) \
                .eq("id", conta["id"]).execute()
            raise
    else:
        col, filtro = get_contas_pagar_col(), {"_id": ObjectId(conta["id"]), "familia_id": familia_id}
        agora = datetime.now(timezone.utc)
        doc = col.find_one_and_update({**filtro, "pago": {"$ne": True}},
                                      {"$set": {"pago": True, "pago_em": agora, "valor": total}})
        if not doc:
            return False
        try:
            tid = lancar_pagamento({**doc, "valor": total}, usuario_id, dia)
        except Exception:
            col.update_one(filtro, {"$set": {"pago": False, "pago_em": None, "valor": doc["valor"]}})
            raise
        col.update_one(filtro, {"$set": {"transacao_id": tid}})
    guardar(familia_id, conta["id"], planejado=conta["valor"], pago={"dia": dia, "quem": quem, "valor": valor})
    return True
