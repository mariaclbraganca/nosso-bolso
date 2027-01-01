"""
Fluxo do aviso de boleto: guarda (uma vez só), reconhece a conta pelo nome que
a família já ensinou e aplica. O que não dá para decidir sozinho espera a
pessoa na tela Planejar e não soma no plano.
"""
from pymongo.errors import DuplicateKeyError

from ia_compras.mongo_client import get_sync_db
from ia_financeiro.boletos_contas import aplicar_boleto, contas_em_volta, dar_baixa
from ia_financeiro.boletos_regras import (
    conta_do_boleto_novo, conta_do_pagamento, eh_aviso_de_fatura, emissor_norm, fatura_paga, id_do_aviso,
    inicio_da_janela, parecida)
from ia_financeiro.contas_detalhe import detalhes


def avisos_col():
    return get_sync_db()["boletos_avisos"]


def emissores_col():
    return get_sync_db()["boletos_emissores"]


def nomes_aprendidos(familia_id: str, emissor: str) -> list:
    d = emissores_col().find_one({"_id": f"{familia_id}|{emissor_norm(emissor)}"})
    return d["nomes"] if d else []


def aprender(familia_id: str, emissor: str, nome: str) -> None:
    """Emissor com dois nomes (cobra duas coisas): o app passa a perguntar qual."""
    emissores_col().update_one({"_id": f"{familia_id}|{emissor_norm(emissor)}"},
                               {"$set": {"familia_id": familia_id}, "$addToSet": {"nomes": nome}}, upsert=True)


def receber(familia_id: str, usuario_id: str, quem: str, tipo: str, emissor: str, valor: float, dia: str) -> dict:
    aviso = {"_id": id_do_aviso(familia_id, tipo, emissor, valor, dia), "familia_id": familia_id, "tipo": tipo,
             "emissor": emissor, "emissor_norm": emissor_norm(emissor), "valor": round(valor, 2), "dia": dia,
             "usuario_id": usuario_id, "quem": quem, "status": "lendo"}
    repetido = avisos_col().find_one({
        "familia_id": familia_id, "tipo": tipo, "emissor_norm": aviso["emissor_norm"], "valor": aviso["valor"],
        "dia": {"$gte": inicio_da_janela(tipo, dia)}})
    if repetido:
        return {"status": "repetido"}
    try:
        avisos_col().insert_one(dict(aviso))
    except DuplicateKeyError:
        return {"status": "repetido"}
    try:
        resultado = _decidir(aviso)
    except Exception:
        avisos_col().delete_one({"_id": aviso["_id"]})  # o app manda de novo depois
        raise
    avisos_col().update_one({"_id": aviso["_id"]}, {"$set": resultado})
    return resultado


def _decidir(aviso: dict) -> dict:
    fam, hoje, valor = aviso["familia_id"], aviso["dia"], aviso["valor"]
    if eh_aviso_de_fatura(aviso):
        return _decidir_fatura(aviso)
    contas = contas_em_volta(fam, hoje[:7])
    nomes = nomes_aprendidos(fam, aviso["emissor"])
    if len(nomes) != 1:
        sugerida = nomes[0] if nomes else parecida(aviso["emissor"], [c["nome"] for c in contas])
        return _perguntar(aviso, contas, sugerida, "duas_contas" if nomes else "desconhecido")
    nome = nomes[0]
    info = detalhes(fam, [c["id"] for c in contas])
    boletos = {k: v["boleto"]["valor"] for k, v in info.items() if v.get("boleto")}

    if aviso["tipo"] == "pago":
        conta, situacao = conta_do_pagamento(contas, nome, valor, hoje, boletos)
        if situacao == "escolher":
            return _perguntar(aviso, contas, nome, "qual_conta")
        if situacao == "pagar" and dar_baixa(fam, conta, valor, aviso["usuario_id"], hoje, aviso["quem"]):
            return {"status": "aplicado", "conta": conta["nome"], "mes": conta["mes"]}
        return {"status": "ja_paga", "conta": nome}

    conta = conta_do_boleto_novo(contas, nome, hoje)
    if conta is None:
        return _perguntar(aviso, contas, nome, "sem_vencimento")
    if conta["pago"]:
        return {"status": "ja_paga", "conta": nome}
    if conta["id"] in boletos and abs(boletos[conta["id"]] - valor) >= 0.005:
        return _perguntar(aviso, contas, nome, "outro_boleto")
    aplicar_boleto(fam, conta, aviso)
    return {"status": "aplicado", "conta": conta["nome"], "mes": conta["mes"]}


def _decidir_fatura(aviso: dict) -> dict:
    fam, valor, dia = aviso["familia_id"], aviso["valor"], aviso["dia"]
    faturas = contas_em_volta(fam, dia[:7], faturas=True)
    fatura, situacao = fatura_paga(faturas, valor)
    if situacao == "escolher":
        return _perguntar(aviso, faturas, None, "qual_fatura")
    if situacao == "pagar" and dar_baixa(fam, fatura, valor, aviso["usuario_id"], dia, aviso["quem"]):
        return {"status": "aplicado", "conta": fatura["nome"], "mes": fatura["mes"]}
    return {"status": "ja_paga"}


def _perguntar(aviso: dict, contas: list, sugerida, motivo: str) -> dict:
    """Vai para o topo do Planejar, com a conta e o vencimento prováveis."""
    conta = None
    if sugerida and aviso["tipo"] == "novo":
        conta = conta_do_boleto_novo(contas, sugerida, aviso["dia"])
    elif sugerida:
        abertas = sorted((c for c in contas if c["nome"] == sugerida and not c["pago"]), key=lambda c: c["vencimento"])
        conta = abertas[0] if abertas else None
    return {"status": "pendente", "motivo": motivo, "sugestao": sugerida,
            "conta_id": conta["id"] if conta else None,
            "vencimento": conta["vencimento"] if conta else None}
