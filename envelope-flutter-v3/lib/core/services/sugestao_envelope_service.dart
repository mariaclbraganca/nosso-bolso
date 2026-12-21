import 'gemini_decision_service.dart';

/// Envelope sugerido para uma compra capturada e de onde veio a sugestão.
typedef EnvelopeSugerido = ({String id, double confianca, bool porIa});

/// Estabelecimento pela primeira palavra (sem números): "DROGASIL 1234" e
/// "Drogasil Centro" são o mesmo lugar.
String _chave(Object? s) => (s as String? ?? '')
    .toLowerCase()
    .replaceAll(RegExp('[áàãâ]'), 'a')
    .replaceAll(RegExp('[éê]'), 'e')
    .replaceAll(RegExp('[óôõ]'), 'o')
    .replaceAll(RegExp(r'[^a-z ]'), ' ')
    .trim()
    .split(RegExp(r'\s+'))
    .first;

/// Sem IA: o envelope que a família mais usou para o mesmo estabelecimento
/// (pela primeira palavra da descrição), se apareceu ao menos 2 vezes.
String? envelopePeloHistorico(String descricao, List<Map<String, dynamic>> transacoes, Set<String> validos) {
  final alvo = _chave(descricao);
  if (alvo.isEmpty) return null;
  final contagem = <String, int>{};
  for (final t in transacoes) {
    final env = t['envelope_id'] as String?;
    if (t['deleted_at'] != null || t['tipo'] != 'despesa' || env == null || !validos.contains(env)) continue;
    if (_chave(t['descricao']) == alvo) contagem[env] = (contagem[env] ?? 0) + 1;
  }
  if (contagem.isEmpty) return null;
  final melhor = contagem.entries.reduce((a, b) => a.value >= b.value ? a : b);
  return melhor.value >= 2 ? melhor.key : null;
}

/// Histórico primeiro (é o que a família já decidiu); sem histórico, o
/// Gemini Decision 2 escolhe entre os envelopes; sem IA, nenhuma sugestão.
Future<EnvelopeSugerido?> sugerirEnvelope({
  required String descricao,
  required double valor,
  required List<Map<String, dynamic>> envelopes,
  required List<Map<String, dynamic>> transacoes,
}) async {
  final ids = {for (final e in envelopes) e['id'] as String};
  final hist = envelopePeloHistorico(descricao, transacoes, ids);
  if (hist != null) return (id: hist, confianca: 0.9, porIa: false);
  if (descricao.trim().isEmpty || envelopes.length < 2) return null;

  final nomes = GeminiDecisionService.idsPara([for (final e in envelopes) e['id'] as String]);
  final porId = {for (final e in nomes.entries) e.key: envelopes.firstWhere((x) => x['id'] == e.value)};
  final exemplos = [
    for (final t in transacoes.take(200))
      if (t['tipo'] == 'despesa' && t['envelope_id'] != null && (t['descricao'] as String? ?? '').isNotEmpty)
        '${t['descricao']} → ${envelopes.where((e) => e['id'] == t['envelope_id']).firstOrNull?['nome_envelope'] ?? '?'}',
  ].take(40).join('\n');
  final r = await GeminiDecisionService.escolher(
    instrucoes: 'Em qual categoria do orçamento da família esta compra deve entrar?',
    entrada: 'Compra: "$descricao", ${valor.toStringAsFixed(2)} reais.\n'
        'Compras anteriores da família (descrição → categoria):\n$exemplos',
    opcoes: {for (final e in porId.entries) e.key: (e.value['nome_envelope'] as String? ?? '')},
  );
  if (r == null || porId[r.escolha] == null) return null;
  return (id: porId[r.escolha]!['id'] as String, confianca: r.confianca, porIa: true);
}
