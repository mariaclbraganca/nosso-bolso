/// Regras que evitam contar a mesma compra duas vezes na fatura e no limite.
library;

String _norm(Object? s) => (s as String? ?? '')
    .toLowerCase()
    .replaceAll(RegExp('[ãâá]'), 'a')
    .trim();

/// Envelope de outro cartão (ex.: "Cartão Alanna", o cartão próprio dela).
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

/// Forma da captura pendente: Pix enviado, cartão do iFood Benefícios (VA) ou crédito.
String formaDaCaptura(Map<String, dynamic> p) => p['tipo_notificacao'] == 'pix_enviado'
    ? 'pix'
    : p['fonte'] == 'ifood'
        ? 'va'
        : 'credito';
