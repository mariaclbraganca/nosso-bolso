"""Pagamento de parte de uma conta mensal (ver routes/fixos.py)."""
from datetime import datetime

from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel, Field

from auth import AuthUser, get_current_user
from database import get_supabase

router = APIRouter()


class PagamentoParcial(BaseModel):
    valor: float = Field(gt=0)


@router.post("/{fixo_id}/pagamento")
def pagar_parte(
    fixo_id: str,
    payload: PagamentoParcial,
    user: AuthUser = Depends(get_current_user),
):
    """Paga parte de uma conta: gera a transação despesa_fixa desse valor e soma
    em valor_pago. Quando o pago alcança o valor da conta, ela fica quitada."""
    db = get_supabase()
    fixo_res = (db.table("gastos_fixos").select("*")
                .eq("id", fixo_id).eq("familia_id", user.familia_id).execute().data)
    if not fixo_res:
        raise HTTPException(status_code=404, detail="Fixo não encontrado")
    fixo = fixo_res[0]
    valor_conta = float(fixo["valor"])
    ja_pago = float(fixo.get("valor_pago") or (valor_conta if fixo.get("pago") else 0))
    falta = round(valor_conta - ja_pago, 2)
    if falta <= 0:
        raise HTTPException(status_code=400, detail="Esta conta já está quitada")
    if payload.valor > falta + 0.005:
        raise HTTPException(status_code=400, detail=f"O valor passa do que falta pagar (R$ {falta:.2f})")

    db.table("transacoes").insert({
        "familia_id": fixo["familia_id"],
        "usuario_id": str(user.id),
        "tipo": "despesa_fixa",
        "valor": round(payload.valor, 2),
        "data": datetime.now().strftime("%Y-%m-%d"),
        "descricao": f"{fixo['nome']} (pagamento parcial {fixo['mes']})",
        "fixo_id": fixo_id,
    }).execute()

    novo_pago = round(ja_pago + payload.valor, 2)
    return db.table("gastos_fixos").update({
        "valor_pago": novo_pago,
        "pago": novo_pago >= valor_conta - 0.005,
    }).eq("id", fixo_id).execute().data[0]
