"""
Pagar um boleto avulso (MongoDB) gera a transação 'despesa_fixa' no Supabase,
igual aos gastos fixos: o trigger de transacoes debita o saldo (TRIGGER_IS_LAW).
O id da transação fica no próprio boleto (transacao_id) para estornar depois.
Boleto pago antes desta regra (sem transacao_id) continua como está.
"""
from datetime import datetime

from database import get_supabase


def lancar_pagamento(doc: dict, usuario_id: str, data: str = None) -> str:
    """Cria a despesa_fixa do boleto (na data do pagamento, se informada) e devolve o id."""
    venc = str(doc.get("vencimento") or "")[:10] or datetime.now().strftime("%Y-%m-%d")
    criada = get_supabase().table("transacoes").insert({
        "familia_id": doc["familia_id"],
        "usuario_id": usuario_id,
        "tipo": "despesa_fixa",
        "valor": round(float(doc["valor"]), 2),
        "data": data or venc,
        "descricao": f"{doc['nome']} (boleto {venc[:7]})",
    }).execute().data
    return criada[0]["id"]


def estornar_pagamento(doc: dict) -> None:
    """Manda para a lixeira a despesa_fixa do boleto (o trigger devolve o saldo)."""
    tid = doc.get("transacao_id")
    if not tid:
        return
    get_supabase().table("transacoes").update({"deleted_at": datetime.now().isoformat()}) \
        .eq("id", tid).eq("familia_id", doc["familia_id"]).is_("deleted_at", "null").execute()
