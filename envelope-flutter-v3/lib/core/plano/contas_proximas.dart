/// Contas em aberto que vencem nos próximos dias, mesmo que o vencimento caia
/// no mês seguinte (dia 30 avisa a conta do dia 2).
library;

import 'plano_mes.dart' show CaixaDoMes;

typedef ContaProxima = ({Map<String, dynamic> conta, DateTime vence, double falta});

/// Quantos dias à frente o app olha.
const diasDeAviso = 7;

String mesDoDia(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}';

/// Dia do vencimento no mês da conta. Dia 31 em mês curto vale o último dia.
DateTime? venceEm(Map<String, dynamic> conta, DateTime hoje) {
  final dia = conta['dia_vencimento'];
  // Boleto avulso guarda a data inteira, não o dia.
  if (dia is! int) return DateTime.tryParse('${conta['vencimento'] ?? ''}');
  final mes = (conta['mes'] as String?) ?? mesDoDia(hoje);
  final ano = int.parse(mes.substring(0, 4)), m = int.parse(mes.substring(5, 7));
  final ultimo = DateTime(ano, m + 1, 0).day;
  return DateTime(ano, m, dia > ultimo ? ultimo : dia);
}

/// Em ordem de vencimento, de hoje até [dias] à frente. Paga não entra.
List<ContaProxima> contasProximas(Iterable<Map<String, dynamic>> contas, DateTime hoje, {int dias = diasDeAviso}) {
  final inicio = DateTime(hoje.year, hoje.month, hoje.day), fim = DateTime(hoje.year, hoje.month, hoje.day + dias);
  final lista = <ContaProxima>[];
  for (final c in contas) {
    final vence = venceEm(c, hoje);
    final falta = ((c['valor'] as num?)?.toDouble() ?? 0) - CaixaDoMes.pagoDe(c);
    if (c['pago'] == true || vence == null || falta <= 0.005) continue;
    if (!vence.isBefore(inicio) && !vence.isAfter(fim)) lista.add((conta: c, vence: vence, falta: falta));
  }
  return lista..sort((a, b) => a.vence.compareTo(b.vence));
}
