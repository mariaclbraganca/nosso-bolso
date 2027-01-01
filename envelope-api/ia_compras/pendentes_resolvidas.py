"""
Pendência já resolvida some para a família inteira, antes de a lista sair.

1. O mesmo cupom (mesmo QR code) lido de novo: fica só o primeiro.
2. Aviso de compra que alguém já digitou: liga o aviso ao lançamento. Só com prova
   forte: mesmo valor e mesma forma, lançamento sem outro aviso e digitado DEPOIS da
   compra, em até 30 minutos, ou em até 24 horas com o nome da loja.

Cada lançamento casa com um aviso só: duas passagens iguais no mesmo dia, com uma
digitada, deixam uma pendente. Na dúvida fica pendente e o app pergunta ao confirmar.
"""
import logging
import re
import unicodedata
from datetime import date, datetime, timedelta
from typing import Optional

from .dedup_notificacao import _FUSO
from .forma_pagamento import forma_pagamento_da_compra

logger = logging.getLogger(__name__)
ANTES = timedelta(minutes=5)  # relógios diferentes entre o banco e o celular
SEM_NOME = timedelta(minutes=30)
COM_NOME = timedelta(hours=24)
_COMUNS = {"supermercado", "mercado", "compra", "lanche", "ltda", "itens"}


def _palavras(texto: Optional[str]) -> set:
    t = unicodedata.normalize("NFKD", texto or "").encode("ascii", "ignore").decode().lower()
    return {p for p in re.findall(r"[a-z0-9]+", t) if len(p) >= 4} - _COMUNS


def _forma(f: Optional[str]) -> Optional[str]:
    return "pix" if f == "debito" else f


def _quando(texto: str) -> datetime:
    """created_at do Supabase (UTC) no horário de Brasília, sem fuso."""
    t = datetime.fromisoformat(re.sub(r"\.\d+", "", texto).replace("Z", "+00:00"))
    return t.astimezone(_FUSO).replace(tzinfo=None) if t.tzinfo else t


def lancamento_do_aviso(aviso: dict, lancados: list) -> Optional[dict]:
    """O lançamento digitado que é, com certeza, a compra deste aviso."""
    forma = _forma(forma_pagamento_da_compra(aviso))
    if not aviso.get("notificado_em") or not forma:
        return None
    hora = datetime.fromisoformat(aviso["notificado_em"])
    dia, nome, achados = date.fromisoformat(str(aviso["data_compra"])[:10]), _palavras(aviso.get("supermercado")), []
    for t in lancados:
        if t.get("origem_ref") == aviso["compra_id"]:
            return t  # ligado antes, mas a captura não chegou a ser atualizada
        if t.get("origem_ref") or _forma(t.get("forma_pagamento")) != forma:
            continue
        if abs(float(t["valor"]) - float(aviso["valor_total"])) >= 0.005:
            continue
        if abs((date.fromisoformat(str(t["data"])[:10]) - dia).days) > 1:
            continue
        depois = _quando(t["created_at"]) - hora
        limite = COM_NOME if nome & _palavras(t.get("descricao")) else SEM_NOME
        if -ANTES <= depois <= limite:
            achados.append((abs(depois), t))
    return min(achados, key=lambda a: a[0])[1] if achados else None


def cupons_repetidos(pendentes: list, com_mesmo_qr: list) -> set:
    """compra_id dos cupons pendentes que já tinham sido lidos antes."""
    chave = lambda c: (c.get("created_at") or "", c["compra_id"])
    return {p["compra_id"] for p in pendentes if p.get("qr_code_url")
            and any(c["qr_code_url"] == p["qr_code_url"] and chave(c) < chave(p) for c in com_mesmo_qr)}


def tirar_resolvidas(db, col, fam: str, pendentes: list) -> list:
    """Resolve o que já tem dono e devolve só o que falta. Um erro aqui nunca esconde a lista."""
    resolvidas = set()

    def resolver(compra_id: str, campos: dict) -> None:
        col.update_one({"compra_id": compra_id, "familia_id": fam, "status_integracao": "pendente"}, {"$set": campos})
        resolvidas.add(compra_id)
        logger.info("pendente resolvida: familia=%s compra_id=%s", fam, compra_id)

    try:
        qrs = [p["qr_code_url"] for p in pendentes if p.get("qr_code_url")]
        if qrs:
            iguais = list(col.find({"familia_id": fam, "qr_code_url": {"$in": qrs},
                                    "status_integracao": {"$in": ["pendente", "confirmado"]}}))
            for compra_id in cupons_repetidos(pendentes, iguais):
                resolver(compra_id, {"status_integracao": "cancelado", "motivo": "cupom_repetido"})

        avisos = [p for p in pendentes if p.get("notificado_em") and p["compra_id"] not in resolvidas]
        if avisos:
            desde = date.fromisoformat(min(str(a["data_compra"])[:10] for a in avisos)) - timedelta(days=1)
            lancados = db.table("transacoes") \
                .select("id, valor, data, descricao, forma_pagamento, origem_ref, created_at") \
                .eq("familia_id", fam).eq("tipo", "despesa").is_("deleted_at", "null") \
                .gte("data", desde.isoformat()).execute().data or []
            for a in sorted(avisos, key=lambda a: a["notificado_em"]):
                t = lancamento_do_aviso(a, lancados)
                if not t:
                    continue
                if not t.get("origem_ref"):
                    # dois celulares pedindo a lista juntos: só um consegue ligar
                    if not db.table("transacoes").update({"origem_ref": a["compra_id"]}).eq("id", t["id"]) \
                            .eq("familia_id", fam).is_("origem_ref", "null").execute().data:
                        continue
                    t["origem_ref"] = a["compra_id"]
                resolver(a["compra_id"], {"status_integracao": "confirmado", "transacao_supabase_id": t["id"]})
    except Exception as e:
        logger.warning("pendentes: não consegui conferir as já lançadas: %s", e)
    return [p for p in pendentes if p["compra_id"] not in resolvidas]
