import 'fatura_cartao.dart' show somarMeses;

/// O que o vale-alimentação traz dos meses anteriores: a sobra soma e o que
/// passou desconta (negativo). Começa no primeiro mês com compra no vale.
/// Mês sem nenhuma compra lançada não conta: pode ser só falta de lançamento.
double sobraDoVale(String mes, Map<String, double> gastoPorMes, double Function(String mes) creditoDe) {
  final meses = [for (final m in gastoPorMes.keys) if (m.compareTo(mes) < 0) m]..sort();
  var saldo = 0.0;
  if (meses.isEmpty) return saldo;
  for (var m = meses.first; m.compareTo(mes) < 0; m = somarMeses(m, 1)) {
    final gasto = gastoPorMes[m] ?? 0, credito = creditoDe(m);
    if (gasto > 0 && credito > 0) saldo += credito - gasto;
  }
  return (saldo * 100).roundToDouble() / 100;
}
