part of 'gemini_monitor_service.dart';

String _montarPrompt(
  Map<String, dynamic> ctx,
  DateTime agora,
  TaxasBrasil taxas,
  List<({String mes, double total})> evolucao,
) {
  final meses = ['jan','fev','mar','abr','mai','jun','jul','ago','set','out','nov','dez'];
  final mesLabel = '${meses[agora.month - 1]}/${agora.year}';

  final porMes = ctx['por_mes'] as Map<String, Map<String, double>>;
  final porEnvMes = ctx['por_envelope_mes'] as Map<String, Map<String, double>>;
  final envNomes = ctx['env_nomes'] as Map<String, String>;
  final envMetas = ctx['env_metas'] as Map<String, double>;

  final fixosPorMes = ctx['fixos_por_mes'] as Map<String, double>? ?? {};

  // Histórico mensal em texto — inclui fixos históricos para análise real
  final historico = porMes.entries.toList()
    ..sort((a, b) => a.key.compareTo(b.key));
  final historicoTexto = historico.map((e) {
    final rec = e.value['receita']?.toStringAsFixed(2) ?? '0';
    final desp = e.value['despesa']?.toStringAsFixed(2) ?? '0';
    final fixos = fixosPorMes[e.key]?.toStringAsFixed(2) ?? '0';
    final totalReal = ((e.value['despesa'] ?? 0) + (fixosPorMes[e.key] ?? 0)).toStringAsFixed(2);
    final saldo = ((e.value['receita'] ?? 0) - (e.value['despesa'] ?? 0) - (fixosPorMes[e.key] ?? 0)).toStringAsFixed(2);
    return '  ${e.key}: receita R\$$rec | despesas variáveis R\$$desp | fixos R\$$fixos | total gasto R\$$totalReal | saldo R\$$saldo';
  }).join('\n');

  final mesAtual = ctx['mes_atual'] as String;

  // Gastos por envelope no mês atual
  final envAtual = porEnvMes.entries
      .where((e) => e.key.startsWith('$mesAtual:'))
      .map((e) {
    final envId = e.key.split(':')[1];
    final nome = envNomes[envId] ?? 'Sem nome';
    final gasto = e.value['total'] ?? 0;
    final meta = envMetas[envId] ?? 0;
    final pct = meta > 0 ? (gasto / meta * 100).toStringAsFixed(0) : '?';
    return '  $nome: R\$${gasto.toStringAsFixed(2)} de R\$${meta.toStringAsFixed(2)} ($pct% da meta)';
  }).join('\n');

  // Histórico por envelope nos meses anteriores (para detectar padrões)
  // Agrupa: envNome -> {mes -> gasto}
  final histEnv = <String, Map<String, double>>{};
  for (final entry in porEnvMes.entries) {
    final parts = entry.key.split(':');
    if (parts.length < 2) continue;
    final mes = parts[0];
    final envId = parts[1];
    if (mes == mesAtual) continue; // mês atual já aparece acima
    final nome = envNomes[envId] ?? 'Sem nome';
    histEnv[nome] ??= {};
    histEnv[nome]![mes] = (histEnv[nome]![mes] ?? 0) + (entry.value['total'] ?? 0);
  }
  // Só mostra envelopes que tiveram algum gasto histórico
  final mesesHistorico = porMes.keys.where((m) => m != mesAtual).toList()..sort();
  final envHistoricoTexto = histEnv.entries
      .where((e) => e.value.values.any((v) => v > 0))
      .map((e) {
    final meta = envMetas.entries
        .firstWhere((m) => envNomes[m.key] == e.key, orElse: () => const MapEntry('', 0))
        .value;
    final cols = mesesHistorico.map((m) => 'R\$${(e.value[m] ?? 0).toStringAsFixed(0)}').join(' | ');
    return '  ${e.key} (meta R\$${meta.toStringAsFixed(0)}): $cols';
  }).join('\n');
  final headerMeses = mesesHistorico.join(' | ');

  // Gasto total do mês atual = despesas variáveis + fixos já lançados
  final gastosVarAtual = (ctx['gasto_atual_mes'] as double);
  final fixosTotal = (ctx['fixos_total'] as double);
  final fixosPendentes = (ctx['fixos_pendentes'] as double);
  final fixosPagosAtual = fixosTotal - fixosPendentes;
  // Gasto real inclui fixos pagos (abastecimento não é gasto)
  final gastosTotalAtual = gastosVarAtual + fixosPagosAtual;
  final fracaoMes = (ctx['fracao_mes'] as double);
  // Projeção considera variáveis + todos os fixos do mês
  final projetadoVar = fracaoMes > 0 ? gastosVarAtual / fracaoMes : gastosVarAtual;
  final projetadoTotal = projetadoVar + fixosTotal;
  final receitaAtual = (ctx['receita_atual_mes'] as double);
  final saldoAtual = receitaAtual - gastosTotalAtual;

  return '''
Você é o Astrix, monitor financeiro inteligente do app Nosso Bolso. Analise os dados abaixo e gere um relatório em JSON.

DATA ATUAL: ${agora.day}/$mesLabel — ${ctx['dias_decorridos']} dias decorridos de ${ctx['dias_decorridos'] + (ctx['dias_restantes'] as int)} dias no mês (${(fracaoMes * 100).toStringAsFixed(0)}% do mês).

HISTÓRICO (últimos 3 meses):
$historicoTexto

MÊS ATUAL ($mesLabel):
- Receita registrada: R\$${receitaAtual.toStringAsFixed(2)}
- Despesas variáveis até hoje: R\$${gastosVarAtual.toStringAsFixed(2)}
- Fixos do mês: R\$${fixosTotal.toStringAsFixed(2)} (R\$${fixosPendentes.toStringAsFixed(2)} ainda pendentes)
- Total gasto até hoje (variáveis + fixos pagos): R\$${gastosTotalAtual.toStringAsFixed(2)}
- Projeção de gasto total ao fim do mês: R\$${projetadoTotal.toStringAsFixed(2)}
- Saldo atual do mês: R\$${saldoAtual.toStringAsFixed(2)}

GASTOS POR ENVELOPE ($mesLabel):
$envAtual

${envHistoricoTexto.isNotEmpty ? '''HISTÓRICO DE GASTOS POR ENVELOPE (meses anteriores):
Formato: envelope (meta mensal): $headerMeses
$envHistoricoTexto

''' : ''}${evolucao.length >= 2 ? '''EVOLUÇÃO DO PATRIMÔNIO (snapshots mensais):
${evolucao.map((e) => '  ${e.mes}: R\$${e.total.toStringAsFixed(2)}').join('\n')}
- Variação total: ${((evolucao.last.total - evolucao.first.total) >= 0 ? '+' : '')}R\$${(evolucao.last.total - evolucao.first.total).toStringAsFixed(2)} (${evolucao.first.total > 0 ? ((evolucao.last.total - evolucao.first.total) / evolucao.first.total * 100).toStringAsFixed(1) : '?'}%)

''' : ''}CONTEXTO ECONÔMICO (Banco Central — ${taxas.dataReferencia}):
- Inflação IPCA 12m: ${taxas.ipcaAnual.toStringAsFixed(2)}% a.a.
- Selic: ${taxas.selicMensal.toStringAsFixed(2)}% a.m.

INSTRUÇÕES:
1. Analise se cada envelope está sendo usado de forma proporcional aos dias decorridos (${(fracaoMes * 100).toStringAsFixed(0)}% do mês). Envelopes acima de ${(fracaoMes * 120).toStringAsFixed(0)}% são preocupantes.
2. Compare os gastos de cada envelope com o histórico dos meses anteriores. Aponte quais envelopes cresceram e quais diminuíram. Use os números reais.
3. Identifique padrões: por exemplo, se "Alimentação" sempre ultrapassa a meta, ou se "Combustível" caiu nos últimos meses.
4. Calcule o gasto total projetado (variáveis extrapoladas + todos os fixos) e compare com a receita registrada.
5. Sugira ações concretas com valores específicos para os 2-3 envelopes mais críticos.
6. Status: "ok" se saldo projetado é positivo e sem padrões preocupantes, "atencao" se há risco moderado em algum envelope ou projeção próxima da renda, "alerta" se projeção ultrapassa a renda ou algum envelope já ultrapassou 100% da meta.

Responda SOMENTE com este JSON (sem markdown):
{
  "status": "ok|atencao|alerta",
  "titulo": "string curta e direta (ex: 'Gastos 23% acima do esperado')",
  "resumo": "string de 1-2 linhas para o card fechado",
  "insights": [
    {
      "categoria": "string (nome da categoria ou tema como 'Receita', 'Projeção')",
      "tipo": "positivo|negativo|neutro",
      "mensagem": "string clara com valores reais",
      "valor_referencia": number_ou_null,
      "variacao_percent": number_ou_null
    }
  ],
  "projecao_mes": "string descrevendo a projeção para fim do mês",
  "padrao_detectado": "string descrevendo padrão de consumo identificado ou null",
  "acoes_recomendadas": ["string com ação concreta", "string"]
}
''';
}
