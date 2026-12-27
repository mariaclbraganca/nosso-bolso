/// As contas em aberto, uma atrás da outra: a que venceu ou vence antes na frente.
library;

import '../plano/contas_proximas.dart' show venceEm;

String chaveNaFila(Map<String, dynamic> c) => '${c['id'] ?? c['_id']}';

int? diasAte(DateTime? vence, DateTime hoje) => vence == null ? null : DateTime.utc(vence.year, vence.month, vence.day).difference(DateTime.utc(hoje.year, hoje.month, hoje.day)).inDays;

List<Map<String, dynamic>> contasEmFila(List<Map<String, dynamic>> contas, DateTime hoje) {
  int d(Map<String, dynamic> c) => diasAte(venceEm(c, hoje), hoje) ?? 999; // sem dia, no fim
  return [for (final c in contas) if (c['pago'] != true) c]..sort((a, b) => d(a) != d(b) ? d(a).compareTo(d(b)) : '${a['nome']}'.compareTo('${b['nome']}'));
}

String quandoVence(int? dias) => switch (dias) {
      null => 'Sem dia marcado',
      0 => 'Vence hoje',
      1 => 'Vence amanhã',
      -1 => 'Venceu ontem',
      < 0 => 'Venceu há ${-dias} dias',
      _ => 'Vence em $dias dias',
    };
