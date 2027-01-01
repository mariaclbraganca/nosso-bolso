"""
Regras dos avisos de boleto do Nubank (sem banco, só decisão):
- "Você tem um novo boleto": conta a pagar no mês em que vence.
- "Boleto pago com sucesso": baixa da conta que já existe, sem outro gasto.
- "Recebemos seu pagamento": baixa da fatura do cartão de valor igual.
O aviso não traz o vencimento: vale o dia de sempre da conta.
"""
import hashlib
from datetime import date, timedelta

from fixos_regras import mes_somado, sem_acento

# O aviso da fatura não diz de qual cartão é; o app manda sempre este nome.
EMISSOR_FATURA = "Fatura do cartão Nubank"

# O mesmo aviso relido (ou em dois celulares) não conta de novo.
JANELA_DIAS = {"novo": 20, "pago": 10}


def emissor_norm(nome) -> str:
    texto = "".join(c if c.isalnum() else " " for c in sem_acento(nome))
    return " ".join(texto.split())


def id_do_aviso(familia_id: str, tipo: str, emissor: str, valor: float, dia: str) -> str:
    chave = f"{familia_id}|{tipo}|{emissor_norm(emissor)}|{round(valor * 100)}|{dia}"
    return hashlib.sha256(chave.encode()).hexdigest()[:32]


def inicio_da_janela(tipo: str, dia: str) -> str:
    return (date.fromisoformat(dia) - timedelta(days=JANELA_DIAS[tipo])).isoformat()


def parecida(emissor: str, nomes: list):
    """Conta cujo nome aparece no emissor ("... DE ENERGIA S/A" → Energia).
    É só sugestão: na primeira vez a pessoa sempre confirma."""
    palavras = set(emissor_norm(emissor).split())
    achadas = {n for n in nomes if emissor_norm(n) and set(emissor_norm(n).split()) <= palavras}
    return achadas.pop() if len(achadas) == 1 else None


def data_no_mes(mes: str, dia: int) -> str:
    ultimo = (date.fromisoformat(mes_somado(mes, 1) + "-01") - timedelta(days=1)).day
    return f"{mes}-{min(max(int(dia or 1), 1), ultimo):02d}"


def conta_do_boleto_novo(contas: list, nome: str, hoje: str):
    """Conta do próximo vencimento: a deste mês, se ainda está em aberto e não
    venceu; senão, a do mês seguinte. None = não há conta com esse nome."""
    mes = hoje[:7]
    por_mes = {c["mes"]: c for c in contas if c["nome"] == nome}
    atual, seguinte = por_mes.get(mes), por_mes.get(mes_somado(mes, 1))
    if atual and not atual["pago"] and atual["vencimento"] >= hoje:
        return atual
    return seguinte or (atual if atual and not atual["pago"] else None)


def conta_do_pagamento(contas: list, nome: str, valor: float, hoje: str, com_boleto: dict):
    """(conta, situação). com_boleto: id da conta → valor do boleto que chegou.
    Situação: 'pagar', 'ja_paga' ou 'escolher' (a pessoa decide)."""
    minhas = sorted((c for c in contas if c["nome"] == nome), key=lambda c: c["vencimento"])
    abertas = [c for c in minhas if not c["pago"]]

    def igual(v):
        return v is not None and abs(float(v) - valor) < 0.005

    for c in abertas:
        if igual(com_boleto.get(c["id"])):
            return c, "pagar"
    ate_agora = [c for c in abertas if c["mes"] <= hoje[:7]]
    iguais = [c for c in ate_agora if igual(c["valor"])]
    if iguais or len(ate_agora) == 1:
        return (iguais or ate_agora)[0], "pagar"
    if ate_agora:
        return None, "escolher"
    if any(c["pago"] and igual(c["valor"]) for c in minhas):
        return None, "ja_paga"  # a pessoa deu baixa no app antes do aviso chegar
    if not any(c["pago"] and c["mes"] == hoje[:7] for c in minhas) and abertas:
        return abertas[0], "pagar"
    return None, "escolher"


def eh_aviso_de_fatura(aviso: dict) -> bool:
    return aviso["tipo"] == "pago" and emissor_norm(aviso["emissor"]) == emissor_norm(EMISSOR_FATURA)


def fatura_paga(faturas: list, valor: float):
    """(fatura, situação), como em conta_do_pagamento. Só o valor igual identifica
    a fatura: adiantamento ou valor diferente, a pessoa decide."""
    iguais = [c for c in faturas if abs(float(c["valor"]) - valor) < 0.005]
    abertas = [c for c in iguais if not c["pago"]]
    if len(abertas) == 1:
        return abertas[0], "pagar"
    return None, "ja_paga" if iguais and not abertas else "escolher"
