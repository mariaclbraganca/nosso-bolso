"""Meta de gasto: um alvo menor que o limite, em uma categoria por mês.

Não mexe em saldo, limite nem "Pode gastar": é só o combinado da família. O que
sobrar só é separado no fim do mês, quando a pessoa confirma."""
from typing import Optional

from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel, Field

from auth import AuthUser, get_current_user
from database import get_supabase
from ia_cuidar.colecoes import metas_gasto_col
from routes.orcamento import _mes_valido

router = APIRouter()


class MetaDeGasto(BaseModel):
    envelope_id: str = Field(min_length=1, max_length=40)
    alvo: float = Field(gt=0, lt=1_000_000)
    destino: Optional[str] = Field(None, max_length=40)  # id do objetivo; vazio = decide no fim
    separado: Optional[float] = Field(None, ge=0, lt=1_000_000)


@router.get("/{mes}")
def ler(mes: str, user: AuthUser = Depends(get_current_user)):
    return metas_gasto_col().find_one({"familia_id": user.familia_id, "mes": _mes_valido(mes)}, {"_id": 0, "familia_id": 0}) or {}


@router.put("/{mes}")
def guardar(mes: str, p: MetaDeGasto, user: AuthUser = Depends(get_current_user)):
    dela = (get_supabase().table("envelopes").select("id").eq("familia_id", user.familia_id)
            .eq("id", p.envelope_id).is_("deleted_at", "null").execute().data)
    if not dela:
        raise HTTPException(404, "Categoria não encontrada")
    metas_gasto_col().update_one({"familia_id": user.familia_id, "mes": _mes_valido(mes)}, {"$set": p.model_dump()}, upsert=True)
    return {"status": "guardada"}


@router.delete("/{mes}")
def apagar(mes: str, user: AuthUser = Depends(get_current_user)):
    metas_gasto_col().delete_one({"familia_id": user.familia_id, "mes": _mes_valido(mes)})
    return {"status": "apagada"}
