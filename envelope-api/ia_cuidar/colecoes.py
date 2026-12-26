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


def ensure_cuidar_indexes():
    perfil_col().create_index([("membro_id", ASCENDING)], unique=True)
    dia_col().create_index([("membro_id", ASCENDING), ("data", DESCENDING)], unique=True)
    exames_col().create_index([("membro_id", ASCENDING), ("data", DESCENDING)], unique=True)
    receitas_col().create_index([("familia_id", ASCENDING), ("chave", ASCENDING)], unique=True)
    forcas_col().create_index([("para", ASCENDING), ("data", DESCENDING), ("de", ASCENDING)], unique=True)
    casa_col().create_index([("familia_id", ASCENDING)], unique=True)
    mesa_col().create_index([("para", ASCENDING), ("chave", ASCENDING), ("de", ASCENDING)], unique=True)
