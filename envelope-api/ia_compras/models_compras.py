from urllib.parse import urlparse
from enum import Enum
from pydantic import BaseModel, Field, field_validator
from typing import Optional
from datetime import datetime
from uuid import UUID

from ia_compras.forma_pagamento import validar_forma


def validar_url_nfce(v: str) -> str:
    """O backend baixa essa URL; só portais fiscais (*.gov.br) são aceitos."""
    url = urlparse((v or "").strip())
    host = (url.hostname or "").lower()
    if url.scheme not in ("http", "https") or not (host == "gov.br" or host.endswith(".gov.br")):
        raise ValueError("URL não é de um portal de NFC-e da SEFAZ (*.gov.br)")
    return v.strip()


class CategoriaItem(str, Enum):
    PROTEINAS = "Proteínas"
    CARBOIDRATOS = "Carboidratos"
    HORTIFRUTI = "Hortifrúti"
    LATICINIOS = "Laticínios"
    PADARIA = "Padaria"
    BEBIDAS = "Bebidas"
    LANCHES = "Lanches"
    TEMPEROS = "Temperos e Condimentos"
    LIMPEZA = "Limpeza"
    HIGIENE = "Higiene Pessoal"
    CONGELADOS = "Congelados"
    GRAOS = "Grãos e Cereais"
    OUTROS = "Outros"


class StatusConsumo(str, Enum):
    ATIVO = "ativo"
    ACABOU = "acabou"
    ESTRAGOU = "estragou"
    EM_CONSUMO = "em_consumo"


class StatusIntegracao(str, Enum):
    PENDENTE = "pendente"
    CONFIRMADO = "confirmado"
    CANCELADO = "cancelado"
    FALHOU = "falhou"


# --- Requests ---

class IngestaoRequest(BaseModel):
    familia_id: UUID
    qr_code_url: str
    # HTML opcional: se enviado, o backend usa direto (raspagem feita pelo
    # cliente). Necessário porque a SEFAZ-GO bloqueia IPs de data center
    # — o app raspa do celular do usuário (IP residencial BR) e manda pronto.
    html_payload: Optional[str] = None

    @field_validator("qr_code_url")
    @classmethod
    def url_valida(cls, v):
        return validar_url_nfce(v)


class FeedbackItemRequest(BaseModel):
    compra_id: str
    nome_padronizado: str
    status: StatusConsumo


class ConfirmarCompraRequest(BaseModel):
    compra_id: str
    familia_id: UUID
    usuario_id: UUID
    envelope_id: UUID
    # Compra no cartão parcelada: a 1ª parcela entra no mês; as demais viram
    # lançamentos futuros (cartao_compromissos).
    parcelas: int = Field(default=1, ge=1, le=24)
    # Escolha feita na tela. App antigo não manda: vale a origem da captura.
    forma_pagamento: Optional[str] = None
    # Cartão da compra no crédito; sem ele, conta no cartão principal.
    cartao_id: Optional[UUID] = None
    # Fatura da 2ª parcela, pelo ciclo do cartão escolhido.
    mes_fatura_parcela2: Optional[str] = Field(default=None, pattern=r"^\d{4}-(0[1-9]|1[0-2])$")

    @field_validator("forma_pagamento")
    @classmethod
    def forma_valida(cls, v):
        return validar_forma(v)


class PlanejamentoRequest(BaseModel):
    familia_id: UUID
    dias: int = 15

    @field_validator("dias")
    @classmethod
    def dias_valido(cls, v):
        if v not in (7, 15, 30):
            raise ValueError("dias deve ser 7, 15 ou 30")
        return v


class ItemExtraidoInput(BaseModel):
    nome_original: str = ""
    nome_padronizado: str
    categoria: str
    quantidade: float = 1.0
    unidade: str = "un"
    valor_unitario: float = 0.0
    valor_total_item: float = 0.0


class IngestaoExtraidaRequest(BaseModel):
    """Payload quando o cliente (mobile) já rodou o Gemini localmente e envia
    o JSON extraído pronto — o backend só salva no MongoDB sem chamar LLM."""
    familia_id: UUID
    qr_code_url: str = ""  # vazio: cupom lido por foto, sem o endereço da nota
    supermercado: str = "Desconhecido"
    data_compra: str  # YYYY-MM-DD
    valor_total: float
    itens: list[ItemExtraidoInput]
    # Se presente, enriquece a compra pendente existente (vinda de notificação
    # Nubank/iFood, sem itens) em vez de criar uma nova — evita duplicata.
    compra_id: Optional[str] = None
    # Forma lida no cupom; None quando ele não diz ou traz mais de uma.
    forma_pagamento: Optional[str] = None


class MergeProdutoRequest(BaseModel):
    produto_manter_id: str
    produto_remover_id: str


class AtualizarPerfilRequest(BaseModel):
    familia_id: UUID
    envelope_supermercado_id: Optional[UUID] = None
    nome_familia: Optional[str] = None
    num_membros: Optional[int] = None
    cesta_basica_inegociavel: Optional[list[str]] = None
    restricoes_alimentares: Optional[list[str]] = None


class NotificacaoIfoodRequest(BaseModel):
    familia_id: UUID
    estabelecimento: str
    valor: float
    data: Optional[str] = None  # YYYY-MM-DD, defaults to today
    # tipo: compra | pix_enviado | pix_recebido. pix_recebido vira RECEITA;
    # os demais viram compra pendente de envelope (gasto). Default = compra.
    tipo: Optional[str] = "compra"
    usuario_id: Optional[UUID] = None  # necessário para lançar receita
    # Horário em que o Android postou a notificação (ISO, horário local). Dá a
    # identidade da compra: mesma loja + valor + horário = a mesma compra, venha
    # de qual celular vier. Ausente em apps antigos.
    notificado_em: Optional[str] = None
    dispositivo: Optional[str] = None  # qual celular enviou (diagnóstico)


# --- Responses ---

class ItemExtraido(BaseModel):
    nome_original: str
    nome_padronizado: str
    categoria: CategoriaItem
    quantidade: float
    unidade: str
    valor_unitario: float
    valor_total_item: float


class CompraExtraida(BaseModel):
    compra_id: str
    supermercado: str
    valor_total: float
    data_compra: datetime
    itens: list[ItemExtraido]
    status_integracao: StatusIntegracao = StatusIntegracao.PENDENTE
    fonte: Optional[str] = None  # "nfce" | "ifood" | None
    forma_pagamento: Optional[str] = None  # None: o app pergunta


class ItemLista(BaseModel):
    nome: str
    categoria: CategoriaItem
    quantidade_sugerida: float
    unidade: str
    preco_estimado: float
    motivo: str
    corte_sugerido: bool = False


class ListaComprasGerada(BaseModel):
    familia_id: str
    dias_cobertura: int
    saldo_envelope: float
    custo_estimado_total: float
    dentro_do_orcamento: bool
    itens: list[ItemLista]
    gerado_em: datetime
