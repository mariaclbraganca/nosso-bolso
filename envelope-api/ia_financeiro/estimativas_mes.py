"""
Estimativa de uma categoria no mês (MongoDB): quanto a pessoa acha que vai
gastar quando o orçado não cobre tudo. Nunca entra em saldo (MONGO_ISOLADO).
"""
import logging

from ia_compras.mongo_client import get_sync_db

_log = logging.getLogger(__name__)


def _col():
    return get_sync_db()["orcamento_estimativas"]


def _id(familia_id: str, mes: str, envelope_id: str) -> str:
    return f"{familia_id}:{mes}:{envelope_id}"


def estimativas(familia_id: str, mes: str) -> dict:
    """envelope_id → estimativa. Sem Mongo, o orçado continua aparecendo."""
    try:
        return {d["envelope_id"]: d["valor"] for d in _col().find({"familia_id": familia_id, "mes": mes})}
    except Exception as e:
        _log.warning("estimativas do mês indisponíveis: %s", e)
        return {}


def guardar(familia_id: str, mes: str, envelope_id: str, valor: float) -> None:
    """Zero apaga a estimativa."""
    chave = _id(familia_id, mes, envelope_id)
    if valor <= 0:
        _col().delete_one({"_id": chave, "familia_id": familia_id})
        return
    _col().update_one({"_id": chave}, {"$set": {
        "familia_id": familia_id, "mes": mes, "envelope_id": envelope_id, "valor": round(valor, 2),
    }}, upsert=True)
