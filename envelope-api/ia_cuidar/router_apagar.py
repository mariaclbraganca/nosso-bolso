"""Apagar meus dados de saúde: direito da pessoa. Vale também para o que os
módulos antigos guardaram. As receitas e as finanças são da família e ficam."""
from __future__ import annotations

from fastapi import APIRouter, Depends

from auth import AuthUser, get_current_user
from database import get_supabase
from ia_cuidar.colecoes import casa_col, dia_col, exames_col, extras_col, forcas_col, mesa_col, mural_col, perfil_col, recados_col
from ia_cuidar.router_mural import tirar
from ia_saude import mongo_client_saude as antigo

router = APIRouter(tags=["cuidar"])


def _colecoes() -> dict:
    return {
        "perfil": perfil_col(), "dias": dia_col(), "exames": exames_col(), "extras": extras_col(),
        "peso": antigo.get_registro_peso_col(), "agua": antigo.get_registro_hidratacao_col(),
        "refeicoes_antigas": antigo.get_registro_refeicoes_col(), "treinos_antigos": antigo.get_registro_exercicio_col(),
        "perfil_antigo": antigo.get_perfil_metabolico_col(), "fotos": antigo.get_fotos_progresso_col(),
        "relatorios": antigo.get_relatorio_monitoramento_col(),
    }


@router.delete("/meus-dados")
def apagar_meus_dados(user: AuthUser = Depends(get_current_user)):
    """Repetir não faz mal: se algo falhar no meio, a pessoa tenta de novo."""
    db = get_supabase()
    apagados = {"jejuns": len(db.table("jejum_registros").delete().eq("usuario_id", user.id).execute().data or [])}
    db.table("jejum_together").delete().or_(f"usuario_a.eq.{user.id},usuario_b.eq.{user.id}").execute()
    db.table("jejum_config").delete().eq("usuario_id", user.id).execute()
    casa_col().update_one({"familia_id": user.familia_id}, {"$unset": {f"restricoes.{user.id}": "", f"reuniao.mostrar.{user.id}": "", f"estados.{user.id}": ""}})
    dela = {"$or": [{"de": user.id}, {"para": user.id}]}
    mesa_col().delete_many(dela)
    forcas_col().delete_many(dela)
    recados_col().delete_many(dela)
    tirar({"membro_id": user.id})
    mural_col().update_many({"familia_id": user.familia_id}, {"$unset": {f"carinhos.{user.id}": ""}})
    for nome, col in _colecoes().items():
        apagados[nome] = col.delete_many({"membro_id": user.id}).deleted_count
    return apagados
