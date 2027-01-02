import re
from pydantic import BaseModel, Field, field_validator, model_validator
from typing import Literal, Optional
from datetime import date
from uuid import UUID

class TransacaoCreate(BaseModel):
    valor: float
    tipo: str
    usuario_id: UUID
    envelope_id: Optional[UUID] = None
    descricao: Optional[str] = None
    data: date = Field(default_factory=date.today)
    familia_id: UUID
    comprovante_url: Optional[str] = None
    forma_pagamento: Optional[str] = None  # credito|debito|pix|dinheiro|va
    cartao_id: Optional[UUID] = None  # cartão da compra no crédito (tabela cartoes)
    # Compra parcelada no crédito: `valor` é a 1ª parcela; o servidor grava as
    # parcelas 2..n junto (tudo ou nada).
    parcelas: Optional[int] = None
    descricao_parcelada: Optional[str] = None
    # Valor das parcelas 2..n (a 1ª, em `valor`, leva o centavo do arredondamento).
    valor_parcela: Optional[float] = None
    # Fatura da 2ª parcela (YYYY-MM); compra no dia do fechamento já pula uma fatura.
    mes_fatura_parcela2: Optional[str] = Field(default=None, pattern=r'^\d{4}-\d{2}$')

    @model_validator(mode='after')
    def validar_envelope_id(self):
        if self.tipo in ('despesa', 'abastecimento') and not self.envelope_id:
            raise ValueError(f'tipo {self.tipo} exige envelope_id')
        if self.tipo == 'receita' and self.envelope_id:
            raise ValueError('tipo receita não pode ter envelope_id')
        return self

    @field_validator('tipo')
    @classmethod
    def tipo_valido(cls, v):
        if v not in ('receita', 'despesa', 'abastecimento'):
            raise ValueError('tipo deve ser receita, despesa ou abastecimento')
        return v

    @field_validator('valor')
    @classmethod
    def valor_positivo(cls, v):
        if v <= 0:
            raise ValueError('valor deve ser maior que zero')
        return v

class AbastecerEnvelope(BaseModel):
    envelope_id: UUID
    valor: float
    usuario_id: UUID
    familia_id: UUID

class ReceitaCreate(BaseModel):
    """Receita: tipo sempre = 'receita', envelope_id sempre = None"""
    valor: float
    usuario_id: UUID
    descricao: Optional[str] = None
    data: date = Field(default_factory=date.today)
    familia_id: UUID
    # dinheiro = recebido em mãos: conta no mês e não soma no saldo do banco
    forma_pagamento: Optional[Literal['pix', 'dinheiro']] = None

    @field_validator('valor')
    @classmethod
    def valor_positivo(cls, v):
        if v <= 0:
            raise ValueError('valor deve ser maior que zero')
        return v

class Usuario(BaseModel):
    id: UUID
    nome: str
    email: str
    familia_id: UUID
    role: str = 'membro'

class GastoFixoCreate(BaseModel):
    nome: str
    valor: float
    mes: str
    familia_id: UUID
    recorrente: bool = False
    dia_vencimento: Optional[int] = None

    @field_validator('dia_vencimento')
    @classmethod
    def dia_valido(cls, v):
        if v is not None and (v < 1 or v > 31):
            raise ValueError('dia_vencimento deve ser entre 1 e 31')
        return v

class TransacaoUpdate(BaseModel):
    valor: Optional[float] = None
    descricao: Optional[str] = None
    envelope_id: Optional[UUID] = None
    data: Optional[date] = None
    forma_pagamento: Optional[str] = None
    cartao_id: Optional[UUID] = None
    limpar_cartao: Optional[bool] = None  # crédito no cartão principal (sem cartao_id)

    @field_validator('forma_pagamento')
    @classmethod
    def forma_valida(cls, v):
        if v is not None and v not in ('pix', 'debito', 'credito', 'va', 'dinheiro'):
            raise ValueError('forma_pagamento deve ser pix, debito, credito, va ou dinheiro')
        return v

    @field_validator('valor')
    @classmethod
    def valor_positivo(cls, v):
        if v is not None and v <= 0:
            raise ValueError('valor deve ser maior que zero')
        return v

def _valida_natureza(v):
    if v is not None and v not in ('consumo', 'objetivo', 'reserva'):
        raise ValueError("natureza deve ser consumo, objetivo ou reserva")
    return v

class EnvelopeCreate(BaseModel):
    nome_envelope: str
    valor_planejado: float
    emoji: str = '📦'
    cor: Optional[str] = None
    familia_id: UUID
    is_reserva: bool = False
    valor_objetivo: Optional[float] = None
    natureza: Optional[str] = None
    temporaria_mes: Optional[str] = None  # 'YYYY-MM': categoria só deste mês

    @field_validator('natureza')
    @classmethod
    def natureza_valida(cls, v):
        return _valida_natureza(v)

    @field_validator('temporaria_mes')
    @classmethod
    def mes_valido(cls, v):
        if v is not None and not re.fullmatch(r'\d{4}-(0[1-9]|1[0-2])', v):
            raise ValueError('temporaria_mes deve ser YYYY-MM')
        return v

class EnvelopeUpdate(BaseModel):
    nome_envelope: Optional[str] = None
    valor_planejado: Optional[float] = None
    emoji: Optional[str] = None
    cor: Optional[str] = None
    is_reserva: Optional[bool] = None
    valor_objetivo: Optional[float] = None
    natureza: Optional[str] = None
    tornar_fixa: Optional[bool] = None  # tira a marca de temporária

    @field_validator('valor_planejado')
    @classmethod
    def valor_positivo(cls, v):
        if v is not None and v < 0:
            raise ValueError('O orçamento do envelope não pode ser negativo')
        return v

    @field_validator('natureza')
    @classmethod
    def natureza_valida(cls, v):
        return _valida_natureza(v)

class RemanejarPayload(BaseModel):
    origem_id: UUID
    destino_id: UUID
    valor: float
    familia_id: UUID
    usuario_id: UUID

    @field_validator('valor')
    @classmethod
    def valor_positivo(cls, v):
        if v <= 0:
            raise ValueError('valor deve ser maior que zero')
        return v

class GastoFixoUpdate(BaseModel):
    pago: Optional[bool] = None
    nome: Optional[str] = None
    valor: Optional[float] = None
    recorrente: Optional[bool] = None
    dia_vencimento: Optional[int] = None

    @field_validator('dia_vencimento')
    @classmethod
    def dia_valido(cls, v):
        if v is not None and (v < 1 or v > 31):
            raise ValueError('dia_vencimento deve ser entre 1 e 31')
        return v

    @field_validator('valor')
    @classmethod
    def valor_positivo(cls, v):
        if v is not None and v <= 0:
            raise ValueError('valor deve ser maior que zero')
        return v


# ═══════════════════════════════════════════════════════════════
# PARCELAS — compras parceladas com contagem regressiva
# ═══════════════════════════════════════════════════════════════
class ParcelaCreate(BaseModel):
    """Uma compra parcelada. O sistema gera N transações automaticamente."""
    descricao: str
    valor_total: float
    num_parcelas: int
    data_primeira: date = Field(default_factory=date.today)
    familia_id: UUID
    usuario_id: UUID
    envelope_id: Optional[UUID] = None
    cartao: Optional[str] = None

    @field_validator('valor_total')
    @classmethod
    def valor_total_positivo(cls, v):
        if v <= 0:
            raise ValueError('valor_total deve ser maior que zero')
        return v

    @field_validator('num_parcelas')
    @classmethod
    def num_parcelas_valido(cls, v):
        if v < 1 or v > 72:
            raise ValueError('num_parcelas deve ser entre 1 e 72')
        return v


# ═══════════════════════════════════════════════════════════════
# NATUREZA DO ENVELOPE — consumo/objetivo/reserva
# ═══════════════════════════════════════════════════════════════
class EnvelopeNatureza(BaseModel):
    """Atualiza a natureza de um envelope (define comportamento no fechamento)."""
    natureza: str

    @field_validator('natureza')
    @classmethod
    def natureza_valida(cls, v):
        if v not in ('consumo', 'objetivo', 'reserva'):
            raise ValueError("natureza deve ser consumo, objetivo ou reserva")
        return v


# ═══════════════════════════════════════════════════════════════
# FECHAMENTO MENSAL
# ═══════════════════════════════════════════════════════════════
class FecharMesPayload(BaseModel):
    familia_id: UUID
    mes: str  # 'YYYY-MM'

    @field_validator('mes')
    @classmethod
    def mes_valido(cls, v):
        import re
        if not re.match(r'^\d{4}-\d{2}$', v):
            raise ValueError("mes deve estar no formato YYYY-MM")
        return v
