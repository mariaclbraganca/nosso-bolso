"""
Rota dos COMPROMISSOS DO CARTÃO — parcelas e assinaturas que caem nas próximas
faturas (tabela cartao_compromissos).
"""
from datetime import datetime, timezone
from typing import Optional
from uuid import UUID

from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel, Field, model_validator

from auth import AuthUser, assert_mesma_familia, get_current_user
from database import get_supabase

router = APIRouter()

_MES = r"^\d{4}-\d{2}$"


class CompromissoCreate(BaseModel):
    familia_id: UUID
    descricao: str = Field(min_length=1, max_length=80)
    valor: float = Field(gt=0)
    mes_fatura: str = Field(pattern=_MES)
    parcela_atual: Optional[int] = Field(default=None, ge=1)
    total_parcelas: Optional[int] = Field(default=None, ge=1)
    cartao: str = Field(default="Nubank", max_length=40)

    @model_validator(mode="after")
    def parcelas_coerentes(self):
        if (self.parcela_atual is None) != (self.total_parcelas is None):
            raise ValueError("Informe parcela atual e total juntos (ou nenhum, para assinatura)")
        if self.parcela_atual is not None and self.parcela_atual > self.total_parcelas:
            raise ValueError("Parcela atual maior que o total")
        return self


class CompromissoUpdate(BaseModel):
    descricao: Optional[str] = Field(default=None, min_length=1, max_length=80)
    valor: Optional[float] = Field(default=None, gt=0)
    total_parcelas: Optional[int] = Field(default=None, ge=1, le=420)


def _da_familia(compromisso_id: str, user: AuthUser) -> dict:
    r = (get_supabase().table("cartao_compromissos").select("*").eq("id", compromisso_id)
         .eq("familia_id", user.familia_id).is_("deleted_at", "null").execute().data)
    if not r:
        raise HTTPException(status_code=404, detail="Não encontrado")
    return r[0]


@router.get("/cartao")
def listar_compromissos(familia_id: str = None, user: AuthUser = Depends(get_current_user)):
    familia_id = assert_mesma_familia(user, familia_id)
    return (get_supabase().table("cartao_compromissos").select("*")
            .eq("familia_id", familia_id).is_("deleted_at", "null")
            .order("mes_fatura").execute().data)


@router.post("/cartao")
def criar_compromisso(payload: CompromissoCreate, user: AuthUser = Depends(get_current_user)):
    fam = assert_mesma_familia(user, str(payload.familia_id))
    data = payload.model_dump()
    data["familia_id"] = fam
    return get_supabase().table("cartao_compromissos").insert(data).execute().data[0]


@router.patch("/cartao/{compromisso_id}")
def editar_compromisso(compromisso_id: str, payload: CompromissoUpdate, user: AuthUser = Depends(get_current_user)):
    """Corrige nome, valor por mês ou total de parcelas (vale para compras antigas também)."""
    atual = _da_familia(compromisso_id, user)
    mudancas = payload.model_dump(exclude_none=True)
    if not mudancas:
        raise HTTPException(status_code=422, detail="Nada para atualizar")
    if "total_parcelas" in mudancas:
        if atual["total_parcelas"] is None:
            raise HTTPException(status_code=422, detail="Assinatura não tem total de parcelas")
        if mudancas["total_parcelas"] < atual["parcela_atual"]:
            raise HTTPException(status_code=422, detail=f"O total precisa ser de pelo menos {atual['parcela_atual']} parcelas")
    return (get_supabase().table("cartao_compromissos").update(mudancas)
            .eq("id", compromisso_id).eq("familia_id", user.familia_id).execute().data[0])


@router.post("/cartao/{compromisso_id}/restaurar")
def restaurar_compromisso(compromisso_id: str, user: AuthUser = Depends(get_current_user)):
    """Desfazer: a parcela ou assinatura excluída volta."""
    r = (get_supabase().table("cartao_compromissos").update({"deleted_at": None})
         .eq("id", compromisso_id).eq("familia_id", user.familia_id).execute().data)
    if not r:
        raise HTTPException(status_code=404, detail="Não encontrado")
    return r[0]


@router.delete("/cartao/{compromisso_id}")
def deletar_compromisso(compromisso_id: str, user: AuthUser = Depends(get_current_user)):
    _da_familia(compromisso_id, user)
    (get_supabase().table("cartao_compromissos").update({"deleted_at": datetime.now(timezone.utc).isoformat()})
     .eq("id", compromisso_id).eq("familia_id", user.familia_id).execute())
    return {"ok": True}
