"""Categoria que entra no mês em andamento: divide o orçado, não cria dinheiro."""
from datetime import datetime
from typing import Optional

from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel, Field

from auth import AuthUser, get_current_user
from database import get_supabase
from ia_financeiro import estimativas_mes
from orcamento_mes import linhas_da_categoria, orcado_efetivo
from routes.orcamento import _dados, _mes_valido

router = APIRouter()


class CategoriaNoMes(BaseModel):
    """[coberto] sai da sobra do mês ou, com [de], do orçado de outra categoria."""
    envelope_id: Optional[str] = None
    nome: Optional[str] = None
    emoji: str = "📦"
    valor: float = Field(gt=0)
    coberto: float = Field(ge=0)
    de: Optional[str] = None
    todos_os_meses: bool = False


class Estimativa(BaseModel):
    valor: float = Field(ge=0)


@router.post("/{mes}/categoria")
def incluir_categoria(mes: str, p: CategoriaNoMes, user: AuthUser = Depends(get_current_user)):
    fam, db = user.familia_id, get_supabase()
    envs, gravadas = _dados(db, fam, _mes_valido(mes))
    orcado = {i["envelope_id"]: i["valor_planejado"] for i in orcado_efetivo(envs, gravadas)}
    nome = (p.nome or "").strip()
    if p.envelope_id is None and not nome:
        raise HTTPException(422, "Dê um nome à categoria")
    if p.envelope_id is not None and p.envelope_id not in orcado:
        raise HTTPException(404, "Categoria não encontrada")
    try:
        linhas_da_categoria(orcado, p.envelope_id or "", p.valor, p.coberto, p.de)
    except ValueError as e:
        raise HTTPException(422, str(e))

    env_id = p.envelope_id
    if env_id is None:
        env_id = db.table("envelopes").insert({
            "nome_envelope": nome, "valor_planejado": p.valor, "emoji": p.emoji, "familia_id": fam,
            "is_reserva": False, "natureza": "consumo", "saldo_atual": 0,
            **({} if p.todos_os_meses else {"temporaria_mes": mes}),
        }).execute().data[0]["id"]
    try:
        falta = round(p.valor - p.coberto, 2)
        estimativas_mes.guardar(fam, mes, env_id, p.valor if falta > 0 else 0)
        linhas = [{"familia_id": fam, "mes": mes, **l}
                  for l in linhas_da_categoria(orcado, env_id, p.valor, p.coberto, p.de)]
        db.table("orcamento_mes").upsert(linhas, on_conflict="familia_id,mes,envelope_id").execute()
        if p.envelope_id and p.todos_os_meses:
            db.table("envelopes").update({"valor_planejado": p.valor}).eq("id", env_id).eq("familia_id", fam).execute()
    except Exception:
        if p.envelope_id is None:  # sem o orçado do mês, a categoria nova inflaria o total
            (db.table("envelopes").update({"deleted_at": datetime.now().isoformat()})
             .eq("id", env_id).eq("familia_id", fam).execute())
        raise
    return {"ok": True, "envelope_id": env_id, "sem_cobertura": falta}


@router.put("/{mes}/{envelope_id}/estimativa")
def trocar_estimativa(mes: str, envelope_id: str, p: Estimativa, user: AuthUser = Depends(get_current_user)):
    fam = user.familia_id
    dono = get_supabase().table("envelopes").select("id").eq("familia_id", fam).eq("id", envelope_id).execute().data
    if not dono:
        raise HTTPException(404, "Categoria não encontrada")
    estimativas_mes.guardar(fam, _mes_valido(mes), envelope_id, p.valor)
    return {"ok": True}
