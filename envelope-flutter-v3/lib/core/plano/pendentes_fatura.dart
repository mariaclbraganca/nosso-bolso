/// Regras que evitam contar a mesma compra duas vezes na fatura e no limite.
library;

String _norm(Object? s) => (s as String? ?? '')
    .toLowerCase()
    .replaceAll(RegExp('[ãâá]'), 'a')
    .trim();

/// Envelope de outro cartão (ex.: "Cartão Bia", o cartão próprio dela).
/// As compras dele contam como gasto do mês, mas não caem na fatura do Nubank:
/// esse cartão é pago pela conta fixa de mesmo nome.
bool ehEnvelopeOutroCartao(Map<String, dynamic> env) => _norm(env['nome_envelope']).startsWith('cartao ');

DateTime? _dia(Object? v) {
  final s = v?.toString() ?? '';
  return s.length >= 10 ? DateTime.tryParse(s.substring(0, 10)) : null;
}

double _valor(Map<String, dynamic> m) => ((m['valor_total'] ?? m['valor']) as num? ?? 0).toDouble();

/// Capturas pendentes que ainda não têm lançamento. Uma captura com despesa
/// lançada de mesmo valor até 1 dia de distância (data da compra × data do
/// lançamento) é a mesma compra lançada por fora (pelo "Gastei" ou direto no
/// banco): sai da conta. Cada despesa casa com uma captura só.
List<Map<String, dynamic>> pendentesSemLancamento(
  List<Map<String, dynamic>> pendentes,
  List<Map<String, dynamic>> transacoes,
) {
  final despesas = [
    for (final t in transacoes)
      if (t['tipo'] == 'despesa' && t['deleted_at'] == null && _dia(t['data']) != null) t,
  ];
  final usadas = <Object?>{};
  final resto = <Map<String, dynamic>>[];
  for (final p in pendentes) {
    final dia = _dia(p['data_compra'] ?? p['data']);
    final par = dia == null
        ? null
        : despesas.where((t) {
            if (usadas.contains(t['id'])) return false;
            if ((_valor(t) - _valor(p)).abs() >= 0.005) return false;
            return _dia(t['data'])!.difference(dia).inDays.abs() <= 1;
          }).firstOrNull;
    if (par == null) {
      resto.add(p);
    } else {
      usadas.add(par['id']);
    }
  }
  return resto;
}

/// Forma que o servidor informou (pela notificação ou pelo cupom); null = não se
/// sabe e a tela pergunta. Débito e Pix são a mesma escolha na tela.
String? formaConhecida(Map<String, dynamic> p) {
  final f = p['forma_pagamento'] as String?;
  if (f != null) return f == 'debito' ? 'pix' : f;
  if (p['tipo_notificacao'] == 'pix_enviado') return 'pix';
  if (p['tipo_notificacao'] == 'compra') return 'credito';
  return p['fonte'] == 'ifood' ? 'va' : null;
}

/// Para somar o que está pendente: sem forma conhecida, conta como crédito.
String formaDaCaptura(Map<String, dynamic> p) => formaConhecida(p) ?? 'credito';

/// O que vai ao servidor ao confirmar: a forma e o cartão escolhidos na tela vão
/// junto, senão a compra descontaria do saldo ou cairia na fatura errada.
Map<String, dynamic> corpoDaConfirmacao({
  required Map<String, dynamic> captura,
  required String envelopeId,
  required Map<String, dynamic> perfil,
  required int parcelas,
  required String forma,
  String? cartaoId,
  String? mesParcela2,
}) =>
    {
      'compra_id': captura['compra_id'],
      'envelope_id': envelopeId,
      'familia_id': perfil['familia_id'],
      'usuario_id': perfil['id'],
      'parcelas': parcelas,
      'forma_pagamento': forma,
      if (cartaoId != null) 'cartao_id': cartaoId,
      if (parcelas > 1 && mesParcela2 != null) 'mes_fatura_parcela2': mesParcela2,
    };
