from pymongo import ASCENDING, DESCENDING

from ia_compras.mongo_client import get_sync_db


def perfil_col():
    return get_sync_db()["cuidar_perfil"]


def dia_col():
    return get_sync_db()["cuidar_dia"]


def exames_col():
    return get_sync_db()["cuidar_exames"]


def receitas_col():
    return get_sync_db()["cuidar_receitas"]


def forcas_col():
    return get_sync_db()["cuidar_forcas"]


def casa_col():
    return get_sync_db()["cuidar_casa"]


def mesa_col():
    return get_sync_db()["cuidar_mesa"]


def extras_col():
    """Conteúdo liberado para uma pessoa só; o que é fica apenas no banco."""
    return get_sync_db()["cuidar_extras"]


def recados_col():
    return get_sync_db()["cuidar_recados"]


def mural_col():
    """Só o que a pessoa quis mostrar para a família."""
    return get_sync_db()["cuidar_mural"]


def afazeres_col():
    """De cada pessoa ou divididos com a casa; o campo `quem` diz quem vê."""
    return get_sync_db()["cuidar_afazeres"]


def metas_gasto_col():
    return get_sync_db()["metas_gasto"]


def ensure_cuidar_indexes():
    afazeres_col().create_index([("chave", ASCENDING)], unique=True)
    afazeres_col().create_index([("familia_id", ASCENDING), ("quem", ASCENDING), ("st", ASCENDING), ("em", DESCENDING)])
    extras_col().create_index([("membro_id", ASCENDING)], unique=True)
    metas_gasto_col().create_index([("familia_id", ASCENDING), ("mes", ASCENDING)], unique=True)
    perfil_col().create_index([("membro_id", ASCENDING)], unique=True)
    dia_col().create_index([("membro_id", ASCENDING), ("data", DESCENDING)], unique=True)
    exames_col().create_index([("membro_id", ASCENDING), ("data", DESCENDING)], unique=True)
    receitas_col().create_index([("familia_id", ASCENDING), ("chave", ASCENDING)], unique=True)
    forcas_col().create_index([("para", ASCENDING), ("data", DESCENDING), ("de", ASCENDING)], unique=True)
    casa_col().create_index([("familia_id", ASCENDING)], unique=True)
    recados_col().create_index([("em", ASCENDING)], expireAfterSeconds=7 * 86400)
    recados_col().create_index([("para", ASCENDING), ("em", DESCENDING)])
    mural_col().create_index([("chave", ASCENDING)], unique=True)
    mural_col().create_index([("familia_id", ASCENDING), ("em", DESCENDING)])
    mesa_col().create_index([("para", ASCENDING), ("chave", ASCENDING), ("de", ASCENDING)], unique=True)
