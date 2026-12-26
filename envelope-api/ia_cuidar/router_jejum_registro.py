"""Corrigir, adicionar ou apagar um jejum de qualquer dia. Só o dono."""
from __future__ import annotations

from datetime import datetime, timedelta, timezone

from fastapi import APIRouter, Depends, HTTPException

from auth import AuthUser, get_current_user
from database import get_supabase
from ia_cuidar import regras

router = APIRouter(tags=["jejum"])


def horarios(payload: dict, agora: datetime) -> tuple[datetime, datetime]:
    """Confere início e fim. Levanta ValueError com a frase que a pessoa vai ler."""
    try:
        ini, fim = (regras.instante(payload[k]) for k in ("iniciado_em", "finalizado_em"))
    except (KeyError, ValueError):
        raise ValueError("Confira os dois horários")
    if ini.tzinfo is None or fim.tzinfo is None:
        raise ValueError("Horário sem fuso")
    if fim > agora + timedelta(minutes=2):
        raise ValueError("O fim não pode estar no futuro")
    if not timedelta(minutes=1) <= fim - ini <= timedelta(hours=48):
        raise ValueError("O fim precisa ser depois do início")
    return ini, fim


def _meu(db, registro_id: str, user: AuthUser) -> dict:
    res = db.table("jejum_registros").select("*").eq("id", registro_id).eq("usuario_id", user.id).execute()
    if not res.data:
        raise HTTPException(status_code=404, detail="Registro não encontrado")
    return res.data[0]


def _campos(payload: dict) -> dict:
    try:
        ini, fim = horarios(payload, datetime.now(timezone.utc))
        meta = regras.meta_jejum(payload.get("meta_horas"))
    except ValueError as erro:
        raise HTTPException(status_code=422, detail=str(erro))
    minutos = int((fim - ini).total_seconds() // 60)
    return {
        "iniciado_em": ini.isoformat(), "finalizado_em": fim.isoformat(),
        "duracao_real_min": minutos, "meta_horas": meta,
        "status": "completo" if meta is None or minutos >= meta * 60 else "interrompido",
    }


@router.post("/jejum/registro")
def adicionar(payload: dict, user: AuthUser = Depends(get_current_user)):
    """Dia esquecido. Entra pronto: não mexe na sequência, que é do trigger."""
    linha = {**_campos(payload), "usuario_id": user.id, "familia_id": user.familia_id}
    return get_supabase().table("jejum_registros").insert(linha).execute().data[0]


@router.put("/jejum/registro/{registro_id}")
def corrigir(registro_id: str, payload: dict, user: AuthUser = Depends(get_current_user)):
    db = get_supabase()
    if _meu(db, registro_id, user)["status"] == "em_andamento":
        raise HTTPException(status_code=409, detail="Este jejum ainda está em andamento")
    return db.table("jejum_registros").update(_campos(payload)) \
        .eq("id", registro_id).eq("usuario_id", user.id).execute().data[0]


@router.put("/jejum/registro/{registro_id}/meta")
def mudar_meta(registro_id: str, payload: dict, user: AuthUser = Depends(get_current_user)):
    """Mudou de ideia no meio do jejum: troca só a meta."""
    db = get_supabase()
    if _meu(db, registro_id, user)["status"] != "em_andamento":
        raise HTTPException(status_code=409, detail="Este jejum já terminou")
    try:
        meta = regras.meta_jejum(payload.get("meta_horas"))
    except ValueError as erro:
        raise HTTPException(status_code=422, detail=str(erro))
    if meta is None:
        raise HTTPException(status_code=422, detail="Horas de jejum inválidas")
    return db.table("jejum_registros").update({"meta_horas": meta}) \
        .eq("id", registro_id).eq("usuario_id", user.id).execute().data[0]


@router.delete("/jejum/registro/{registro_id}")
def descartar(registro_id: str, user: AuthUser = Depends(get_current_user)):
    db = get_supabase()
    _meu(db, registro_id, user)
    db.table("jejum_registros").delete().eq("id", registro_id).eq("usuario_id", user.id).execute()
    return {"status": "descartado"}
