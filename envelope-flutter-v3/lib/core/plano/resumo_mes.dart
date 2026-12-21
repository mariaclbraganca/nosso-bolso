/// Resumo do mês do Extrato: Ganho, Gasto e Sobrando.
///
/// Gasto = compras do mês (Pix, débito, crédito, VA) + contas pagas no mês
/// (fixos e boletos), sem as faturas de cartão: as compras no cartão já
/// entram pelo dia da compra, somar a fatura contaria a mesma compra 2 vezes.
/// As contas vêm da lista da aba Contas (não de `despesa_fixa`), porque nem
/// toda conta marcada como paga virou lançamento.
library;

import 'caixa_mes.dart';

class ResumoMes {
  const ResumoMes({required this.ganho, required this.compras, required this.contasPagas});
  final double ganho;
  final double compras;
  final double contasPagas;
  double get gasto => compras + contasPagas;
  double get sobrando => ganho - gasto;
}

String _norm(Object? s) => (s as String? ?? '')
    .toLowerCase()
    .replaceAll(RegExp('[ãâá]'), 'a')
    .replaceAll(RegExp('[éê]'), 'e')
    .trim();

/// A conta é a fatura de um cartão? ("Fatura Aruã", "Fatura Nubank",
/// "Cartão Alanna" quando há um cartão com esse nome.)
bool ehContaDeCartao(Map<String, dynamic> conta, Iterable<String> nomesCartoes) {
  final n = _norm(conta['nome']);
  return n.startsWith('fatura') || nomesCartoes.any((c) => _norm(c) == n);
}

ResumoMes calcularResumoMes({
  required List<Map<String, dynamic>> transacoes,
  required String mes,
  required List<Map<String, dynamic>> contas,
  required Iterable<String> nomesCartoes,
}) {
  double ganho = 0, compras = 0, contasPagas = 0;
  for (final t in transacoes) {
    if (t['deleted_at'] != null) continue;
    final data = t['data']?.toString() ?? t['created_at']?.toString() ?? '';
    if (!data.startsWith(mes)) continue;
    final v = (t['valor'] as num?)?.toDouble() ?? 0;
    if (t['tipo'] == 'receita') ganho += v;
    if (t['tipo'] == 'despesa') compras += v;
  }
  for (final c in contas) {
    if (!ehContaDeCartao(c, nomesCartoes)) contasPagas += CaixaDoMes.pagoDe(c);
  }
  return ResumoMes(ganho: ganho, compras: compras, contasPagas: contasPagas);
}
