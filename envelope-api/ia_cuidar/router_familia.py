"""A meta somada da semana e o encontro da família.

Cada pessoa aparece só como "cuidou de si hoje". Nada de treino, humor, dor ou
medida; quem prefere sozinho fica de fora da conta e da lista.
"""
from __future__ import annotations

from datetime import datetime, timedelta, timezone

from fastapi import APIRouter, Depends, HTTPException

from auth import AuthUser, get_current_user
from database import get_supabase
from ia_cuidar.colecoes import casa_col, dia_col, perfil_col

router = APIRouter(prefix="/familia", tags=["cuidar"])
CUIDADOS_POR_PESSOA = 3
COMO_FOI = {"fizemos", "parte", "nao"}


def _hoje():
    return (datetime.now(timezone.utc) - timedelta(hours=3)).date()


def somar(moradores: dict[str, str], sozinhos: set[str], dias: list[dict], hoje: str, eu: str) -> dict:
    """[dias]: {membro_id, data, treinos}. Um cuidado por dia, por pessoa."""
    juntos = {i: n for i, n in moradores.items() if i not in sozinhos}
    cuidou = {(d["membro_id"], d["data"]) for d in dias if d.get("treinos") and d["membro_id"] in juntos}
    return {
        "somados": len(cuidou),
        "meta": CUIDADOS_POR_PESSOA * len(juntos),
        "hoje": sorted(juntos[i] for i, data in cuidou if data == hoje and i != eu),
        "participo": eu in juntos,
    }


def de_fora(user: AuthUser, casa: dict[str, str]) -> set[str]:
    """Quem prefere sozinho ou ainda não respondeu à entrevista não entra na soma da casa."""
    perfis = {p["membro_id"]: p for p in perfil_col().find(
        {"familia_id": user.familia_id}, {"_id": 0, "membro_id": 1, "entrevista.junto": 1, "exercicios.ok": 1})}
    return {i for i in casa if not (perfis.get(i, {}).get("exercicios") or {}).get("ok")
            or "nao" in ((perfis[i].get("entrevista") or {}).get("junto") or [])}


@router.get("")
def semana(user: AuthUser = Depends(get_current_user)):
    linhas = get_supabase().table("usuarios").select("id, nome").eq("familia_id", user.familia_id).execute().data or []
    casa = {str(m["id"]): str(m.get("nome") or "").split(" ")[0] or "Alguém da família" for m in linhas}
    hoje = _hoje()
    segunda = hoje - timedelta(days=hoje.weekday())
    dias = list(dia_col().find(
        {"familia_id": user.familia_id, "data": {"$gte": segunda.isoformat(), "$lte": hoje.isoformat()}},
        {"_id": 0, "membro_id": 1, "data": 1, "treinos": 1},
    ))
    sozinhos = de_fora(user, casa)
    encontro = (casa_col().find_one({"familia_id": user.familia_id}, {"encontro": 1}) or {}).get("encontro")
    return {**somar(casa, sozinhos, dias, hoje.isoformat(), user.id), "encontro": encontro}


@router.put("/encontro")
def encontro(payload: dict, user: AuthUser = Depends(get_current_user)):
    """Uma ação combinada por semana; no encontro seguinte, como foi."""
    acao, como = payload.get("acao"), payload.get("como")
    if not isinstance(acao, str) or not 3 <= len(acao.strip()) <= 120 or (como is not None and como not in COMO_FOI) or set(payload) - {"acao", "como"}:
        raise HTTPException(status_code=422, detail="Escolha uma ação para a semana")
    casa_col().update_one(
        {"familia_id": user.familia_id},
        {"$set": {"encontro": {"acao": acao.strip(), "em": _hoje().isoformat(), "anterior": como}}}, upsert=True,
    )
    return {"status": "guardado"}
