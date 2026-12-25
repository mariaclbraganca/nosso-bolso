"""
Liga a compra parcelada (transação) às parcelas futuras dela (MongoDB), para
editar ou excluir a compra corrigir as parcelas. Nunca entra em saldo
(MONGO_ISOLADO): o que vale no plano é a linha de cartao_compromissos.
"""
import logging

from ia_compras.mongo_client import get_sync_db

_log = logging.getLogger(__name__)


def _col():
    return get_sync_db()["parcelas_vinculo"]


def vincular(familia_id: str, transacao_id: str, compromisso_id: str) -> None:
    """Sem Mongo a compra entra do mesmo jeito; só perde a correção automática."""
    try:
        _col().update_one({"_id": transacao_id}, {"$set": {
            "familia_id": familia_id, "compromisso_id": compromisso_id, "saiu_com_a_compra": False,
        }}, upsert=True)
    except Exception as e:
        _log.warning("parcelas sem vínculo com a compra: %s", e)


def achar(familia_id: str, transacao_id: str) -> dict | None:
    return _col().find_one({"_id": transacao_id, "familia_id": familia_id})


def marcar_saida(familia_id: str, transacao_id: str, saiu: bool) -> None:
    _col().update_one({"_id": transacao_id, "familia_id": familia_id}, {"$set": {"saiu_com_a_compra": saiu}})


def esquecer(familia_id: str, transacao_id: str) -> None:
    try:
        _col().delete_one({"_id": transacao_id, "familia_id": familia_id})
    except Exception as e:
        _log.warning("vínculo de parcelas não apagado: %s", e)
