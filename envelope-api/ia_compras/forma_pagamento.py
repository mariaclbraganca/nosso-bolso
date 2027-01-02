"""Como a compra foi paga. Crédito, VA e dinheiro vivo não mexem no saldo geral;
Pix e débito descontam. Errar aqui desconta duas vezes ou nenhuma."""
FORMAS = ("pix", "debito", "credito", "va", "dinheiro")


def validar_forma(v: str | None) -> str | None:
    """Escolha da pessoa na tela: fora da lista é erro, nunca um palpite."""
    if v is not None and v not in FORMAS:
        raise ValueError("forma_pagamento deve ser pix, debito, credito, va ou dinheiro")
    return v


def forma_do_cupom(v: str | None) -> str | None:
    """Forma lida no cupom: se não for reconhecida, fica sem e o app pergunta.
    "Dinheiro" também pergunta: o caixa às vezes registra assim o que foi pago no Pix."""
    return v if v in FORMAS and v != "dinheiro" else None


def forma_pagamento_da_compra(compra: dict) -> str | None:
    """Pela origem da captura; sem ela, pelo que está escrito no cupom."""
    if compra.get("fonte") == "ifood":
        return "va"
    pela_captura = {"compra": "credito", "pix_enviado": "pix"}.get(compra.get("tipo_notificacao"))
    return pela_captura or forma_do_cupom(compra.get("forma_pagamento"))
