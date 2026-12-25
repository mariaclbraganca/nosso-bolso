"""
Detalhe de cada conta no plano (MongoDB): valor planejado antes do boleto, o
boleto que chegou e quem pagou. É só informação para a tela Planejar: nunca
entra em cálculo de saldo (MONGO_ISOLADO).
"""
import logging

from ia_compras.mongo_client import get_sync_db

_log = logging.getLogger(__name__)


def _col():
    return get_sync_db()["contas_detalhe"]


def detalhes(familia_id: str, ids: list) -> dict:
    return {d["_id"]: {k: d[k] for k in ("planejado", "boleto", "pago") if k in d}
            for d in _col().find({"familia_id": familia_id, "_id": {"$in": ids}})}


def guardar(familia_id: str, conta_id: str, planejado: float = None, **campos) -> None:
    """Guarda boleto/pago. O planejado só entra na primeira vez."""
    atual = _col().find_one({"_id": conta_id, "familia_id": familia_id}) or {}
    if planejado is not None and "planejado" not in atual:
        campos["planejado"] = round(planejado, 2)
    if campos:
        _col().update_one({"_id": conta_id}, {"$set": {**campos, "familia_id": familia_id}}, upsert=True)


def esquecer_planejado(familia_id: str, conta_id: str) -> None:
    """A pessoa trocou o valor à mão: ele passa a ser o planejado."""
    try:
        _col().update_one({"_id": conta_id, "familia_id": familia_id}, {"$unset": {"planejado": ""}})
    except Exception as e:  # sem Mongo, a troca do valor vale do mesmo jeito
        _log.warning("detalhe da conta não atualizado: %s", e)
