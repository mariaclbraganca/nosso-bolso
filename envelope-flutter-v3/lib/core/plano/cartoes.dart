/// Cartões de crédito da família, cada um com o próprio ciclo de fatura
/// (Nubank fecha dia 30 e vence dia 7; o da Alanna fecha dia 7 e vence dia 14).
library;

import 'fatura_cartao.dart' show somarMeses;

class Cartao {
  const Cartao({
    required this.id,
    required this.nome,
    required this.diaFechamento,
    required this.diaVencimento,
    this.titularId,
    this.principal = false,
  });

  factory Cartao.deMapa(Map<String, dynamic> m) => Cartao(
        id: m['id'] as String,
        nome: m['nome'] as String? ?? 'Cartão',
        diaFechamento: (m['dia_fechamento'] as num?)?.toInt() ?? 30,
        diaVencimento: (m['dia_vencimento'] as num?)?.toInt() ?? 7,
        titularId: m['titular_id'] as String?,
        principal: m['principal'] == true,
      );

  /// Antes da tabela `cartoes` existir: só o Nubank, como o app sempre fez.
  static const padrao = Cartao(id: 'nubank', nome: 'Nubank', diaFechamento: 30, diaVencimento: 7, principal: true);

  final String id;
  final String nome;
  final int diaFechamento;
  final int diaVencimento;
  final String? titularId;
  final bool principal;

  /// Mês em que fecha a fatura que vence em [mesVenc] ('YYYY-MM').
  String mesDoFechamento(String mesVenc) => diaVencimento > diaFechamento ? mesVenc : somarMeses(mesVenc, -1);

  /// Compras de [ini] (inclusive) até [fim] (exclusive) caem na fatura que
  /// vence em [mesVenc]: a compra do dia do fechamento já vai para a próxima.
  ({String ini, String fim}) ciclo(String mesVenc) {
    final fecha = mesDoFechamento(mesVenc);
    return (ini: _dia(somarMeses(fecha, -1), diaFechamento), fim: _dia(fecha, diaFechamento));
  }

  /// Fatura que vence em [mesVenc] contém a compra feita em [data] ('YYYY-MM-DD')?
  bool naFatura(String data, String mesVenc) {
    final c = ciclo(mesVenc);
    return data.compareTo(c.ini) >= 0 && data.compareTo(c.fim) < 0;
  }

  /// Mês de vencimento da fatura onde cai uma compra feita em [data].
  String mesVencDaCompra(String data) {
    var mes = data.substring(0, 7);
    for (var i = 0; i < 3; i++) {
      if (naFatura(data, mes)) return mes;
      mes = somarMeses(mes, 1);
    }
    return mes;
  }

  /// Data 'YYYY-MM-DD' do vencimento da fatura de [mesVenc].
  String vencimento(String mesVenc) => _dia(mesVenc, diaVencimento);
}

String _dia(String mes, int dia) {
  final ultimo = DateTime(int.parse(mes.substring(0, 4)), int.parse(mes.substring(5, 7)) + 1, 0).day;
  return '$mes-${(dia < ultimo ? dia : ultimo).toString().padLeft(2, '0')}';
}

/// Uma compra no crédito, já com o cartão resolvido.
typedef CompraCartao = ({
  String? id, // transação (null nas capturas pendentes)
  String cartaoId,
  String data,
  double valor,
  String descricao,
  String? usuarioId,
  String? envelopeId,
  bool pendente,
});

/// Cartão de uma despesa no crédito: o campo `cartao_id`; sem ele, o envelope
/// antigo "Cartão <nome>" aponta o cartão; senão, o cartão principal.
String? cartaoDaDespesa(Map<String, dynamic> t, List<Cartao> cartoes, Map<String, String> envelopeParaCartao) {
  final id = t['cartao_id'] as String?;
  if (id != null) return id;
  final forma = t['forma_pagamento'] as String?;
  if (forma != null && forma != 'credito') return null;
  final porEnvelope = envelopeParaCartao[t['envelope_id']];
  if (porEnvelope != null) return porEnvelope;
  return cartoes.where((c) => c.principal).firstOrNull?.id ?? cartoes.firstOrNull?.id;
}

/// Total da fatura de [cartao] que vence em [mesVenc]: compras do ciclo mais
/// parcelas e assinaturas (estas são só do cartão principal).
double totalDaFatura(Cartao cartao, String mesVenc, List<CompraCartao> compras, double parcelasEAssinaturas) =>
    compras
        .where((c) => c.cartaoId == cartao.id && cartao.naFatura(c.data, mesVenc))
        .fold(0.0, (s, c) => s + c.valor) +
    (cartao.principal ? parcelasEAssinaturas : 0);

/// Fatura aberta hoje: a que vence no próximo vencimento ainda por vir.
String mesDaFaturaAberta(Cartao cartao, DateTime hoje) {
  final hojeIso = '${hoje.year}-${hoje.month.toString().padLeft(2, '0')}-${hoje.day.toString().padLeft(2, '0')}';
  return cartao.mesVencDaCompra(hojeIso);
}
