"""
"É a mesma compra": a pessoa já tinha lançado e o aviso ou o cupom chegou depois.
Liga a captura ao lançamento que existe, sem criar outro gasto. O valor do cartão
ou do papel vale mais que o digitado: corrige os centavos esquecidos.
"""
from uuid import UUID

from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel

from auth import AuthUser, get_current_user
from database import get_supabase
from .mongo_client import get_compras_collection

router = APIRouter()
DIFERENCA_MAX = 1.0  # só centavos: diferença maior é outra compra ou outro valor


class JaLancada(BaseModel):
    transacao_id: UUID


@router.post("/{compra_id}/ja-lancada")
def ja_lancada(compra_id: str, payload: JaLancada, user: AuthUser = Depends(get_current_user)):
    fam, tid = user.familia_id, str(payload.transacao_id)
    col, db = get_compras_collection(), get_supabase()
    compra = col.find_one({"compra_id": compra_id, "familia_id": fam})
    if not compra:
        raise HTTPException(404, "Compra não encontrada")
    if compra.get("transacao_supabase_id") == tid and compra["status_integracao"] == "confirmado":
        return {"transacao_id": tid, "valor_corrigido": False}  # toque repetido
    if compra["status_integracao"] != "pendente":
        raise HTTPException(400, f"Compra já está com status {compra['status_integracao']}")

    achada = (db.table("transacoes").select("id, valor, origem_ref").eq("id", tid).eq("familia_id", fam)
              .eq("tipo", "despesa").is_("deleted_at", "null").execute().data)
    if not achada:
        raise HTTPException(404, "Lançamento não encontrado")
    antes, mudar = achada[0], {}
    certo = round(float(compra.get("valor_total") or 0), 2)
    diferenca = abs(certo - float(antes["valor"]))
    # Lançamento que já veio de outro aviso tem o valor do cartão: não mexe.
    if not antes.get("origem_ref"):
        mudar["origem_ref"] = compra_id
        if certo > 0 and 0.005 <= diferenca < DIFERENCA_MAX:
            mudar["valor"] = certo
    if mudar:
        db.table("transacoes").update(mudar).eq("id", tid).eq("familia_id", fam).execute()
    col.update_one({"compra_id": compra_id, "familia_id": fam},
                   {"$set": {"status_integracao": "confirmado", "transacao_supabase_id": tid}})
    return {"transacao_id": tid, "valor_corrigido": "valor" in mudar}
