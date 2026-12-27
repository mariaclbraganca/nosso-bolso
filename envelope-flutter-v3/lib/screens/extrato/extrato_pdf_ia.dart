part of 'extrato_pdf.dart';

class AnaliseIA {
  final String status;
  final String titulo;
  final List<InsightIA> insights;
  final String? projecaoMes;
  final List<String> acoesRecomendadas;

  const AnaliseIA({
    required this.status,
    required this.titulo,
    required this.insights,
    this.projecaoMes,
    required this.acoesRecomendadas,
  });

  factory AnaliseIA.fromJson(Map<String, dynamic> j) => AnaliseIA(
    status: j['status'] as String? ?? 'ok',
    titulo: j['titulo'] as String? ?? '',
    insights: (j['insights'] as List? ?? [])
        .map((i) => InsightIA.fromJson(i as Map<String, dynamic>))
        .toList(),
    projecaoMes: j['projecao_mes'] as String?,
    acoesRecomendadas: List<String>.from(j['acoes_recomendadas'] as List? ?? []),
  );
}

class InsightIA {
  final String categoria;
  final String tipo;
  final String mensagem;
  const InsightIA({required this.categoria, required this.tipo, required this.mensagem});
  factory InsightIA.fromJson(Map<String, dynamic> j) => InsightIA(
    categoria: j['categoria'] as String? ?? '',
    tipo: j['tipo'] as String? ?? 'neutro',
    mensagem: j['mensagem'] as String? ?? '',
  );
}

Future<AnaliseIA> _analisarComGemini({
  required String mes,
  required String mesLabel,
  required List<Map<String, dynamic>> rows,
  required double totalReceita,
  required double totalDespesa,
  required double totalAbast,
  required double saldo,
  required Map<String, double> porEnvelope,
  required NumberFormat fmt,
}) async {
  final envOrdenados = porEnvelope.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
  final envLinhas = envOrdenados.map((e) => '  - ${e.key}: ${fmt.format(e.value)}').join('\n');

  final despesas = rows.where((t) => t['tipo'] == 'despesa').toList()
    ..sort((a, b) => ((b['valor'] as num?) ?? 0).compareTo((a['valor'] as num?) ?? 0));
  final top5 = despesas.take(5).map((t) =>
      '  - ${t['descricao']}: ${fmt.format((t['valor'] as num?)?.toDouble() ?? 0)}'
      ' (${(t['envelopes'] as Map?)?['nome_envelope'] ?? 'sem categoria'})').join('\n');

  final pctDespesa = totalReceita > 0 ? (totalDespesa / totalReceita * 100) : 0.0;

  final prompt = '''
Voce e o Astrix, assistente financeiro do app Nosso Bolso. Analise os dados abaixo e retorne SOMENTE um JSON valido (sem markdown).

DADOS DO MES ($mesLabel):
- Receita: ${fmt.format(totalReceita)}
- Despesas variaveis: ${fmt.format(totalDespesa)} (${pctDespesa.toStringAsFixed(1)}% da receita)
- Aportes em envelopes: ${fmt.format(totalAbast)}
- Saldo: ${fmt.format(saldo)} (${saldo >= 0 ? 'positivo' : 'NEGATIVO'})
- Transacoes: ${rows.length}

GASTOS POR CATEGORIA:
$envLinhas

TOP 5 MAIORES DESPESAS:
$top5

Retorne este JSON exato:
{
  "status": "ok|atencao|alerta",
  "titulo": "frase curta e direta (ex: Gastos 23% acima do esperado)",
  "insights": [
    {"categoria": "nome", "tipo": "positivo|negativo|neutro", "mensagem": "frase com valor real"}
  ],
  "projecao_mes": "frase sobre o que esperar ate o fim do mes",
  "acoes_recomendadas": ["acao 1 com valor especifico", "acao 2", "acao 3"]
}

Regras: status alerta se saldo negativo ou alguma categoria passou de 100% do planejado. status atencao se saldo < 20% da receita. Use no maximo 4 insights. Sem markdown, sem acentos no JSON.
''';

  final body = {
    'contents': [{'parts': [{'text': prompt}]}],
    'generationConfig': {'temperature': 0.2, 'maxOutputTokens': 800},
  };

  final resp = await GeminiKeyService.post(body, timeout: const Duration(seconds: 45));
  if (resp.statusCode != 200) throw Exception('Gemini ${resp.statusCode}');

  final data = jsonDecode(resp.body) as Map<String, dynamic>;
  final text = data['candidates'][0]['content']['parts'][0]['text'] as String;
  final json = jsonDecode(geminiExtrairJson(text)) as Map<String, dynamic>;
  return AnaliseIA.fromJson(json);
}
