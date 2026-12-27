part of 'gemini_monitor_service.dart';

Map<String, dynamic> _montarContexto({
  required List<Map<String, dynamic>> transacoes,
  required List<Map<String, dynamic>> envelopes,
  required List<Map<String, dynamic>> fixos,
  required List<Map<String, dynamic>> fixosHistorico,
  required TaxasBrasil taxas,
  required DateTime agora,
}) {
  // Agrupa por mês
  final porMes = <String, Map<String, double>>{};
  final porEnvelopeMes = <String, Map<String, double>>{};

  for (final t in transacoes) {
    final data = t['data']?.toString() ?? '';
    if (data.length < 7) continue;
    final mes = data.substring(0, 7);
    final valor = (t['valor'] as num?)?.toDouble() ?? 0;
    final tipo = t['tipo'] as String? ?? '';
    final envId = t['envelope_id'] as String? ?? 'sem_envelope';

    porMes[mes] ??= {'receita': 0, 'despesa': 0, 'abastecimento': 0};
    if (tipo == 'receita') porMes[mes]!['receita'] = (porMes[mes]!['receita'] ?? 0) + valor;
    if (tipo == 'despesa') porMes[mes]!['despesa'] = (porMes[mes]!['despesa'] ?? 0) + valor;
    if (tipo == 'abastecimento') porMes[mes]!['abastecimento'] = (porMes[mes]!['abastecimento'] ?? 0) + valor;

    final chave = '$mes:$envId';
    porEnvelopeMes[chave] ??= {'total': 0};
    if (tipo == 'despesa') {
      porEnvelopeMes[chave]!['total'] = (porEnvelopeMes[chave]!['total'] ?? 0) + valor;
    }
  }

  // Envelopes com nome para cruzar
  final envNomes = <String, String>{
    for (final e in envelopes)
      (e['id'] as String? ?? ''): (e['nome_envelope'] as String? ?? 'Sem nome'),
  };
  final envMetas = <String, double>{
    for (final e in envelopes)
      (e['id'] as String? ?? ''): (e['valor_planejado'] as num?)?.toDouble() ??
                                  (e['valor_objetivo'] as num?)?.toDouble() ?? 0,
  };

  // Resumo de dias decorridos no mês atual
  final diasNoMes = DateTime(agora.year, agora.month + 1, 0).day;
  final diasDecorridos = agora.day;
  final diasRestantes = diasNoMes - diasDecorridos;
  final fracaoMes = diasDecorridos / diasNoMes;

  // Gasto atual no mês corrente
  final mesAtual = '${agora.year}-${agora.month.toString().padLeft(2, '0')}';
  final gastosAtual = porMes[mesAtual]?['despesa'] ?? 0;
  final receitaAtual = porMes[mesAtual]?['receita'] ?? 0;
  final totalFixos = fixos.fold<double>(0, (s, f) => s + ((f['valor'] as num?)?.toDouble() ?? 0));
  final fixosPagos = fixos.where((f) => f['pago'] == true).fold<double>(0, (s, f) => s + ((f['valor'] as num?)?.toDouble() ?? 0));

  // Agrega fixos históricos por mês para dar contexto real à IA
  final fixosPorMes = <String, double>{};
  for (final f in fixosHistorico) {
    final mes = f['mes'] as String? ?? '';
    final valor = (f['valor'] as num?)?.toDouble() ?? 0;
    fixosPorMes[mes] = (fixosPorMes[mes] ?? 0) + valor;
  }

  // Garante que meses com apenas fixos (sem transações) apareçam no histórico
  for (final entry in fixosPorMes.entries) {
    porMes[entry.key] ??= {'receita': 0, 'despesa': 0, 'abastecimento': 0};
  }

  return {
    'mes_atual': mesAtual,
    'dias_decorridos': diasDecorridos,
    'dias_restantes': diasRestantes,
    'fracao_mes': fracaoMes,
    'por_mes': porMes,
    'por_envelope_mes': porEnvelopeMes,
    'env_nomes': envNomes,
    'env_metas': envMetas,
    'gasto_atual_mes': gastosAtual,
    'receita_atual_mes': receitaAtual,
    'fixos_total': totalFixos,
    'fixos_pagos': fixosPagos,
    'fixos_pendentes': totalFixos - fixosPagos,
    'fixos_por_mes': fixosPorMes,
  };
}
