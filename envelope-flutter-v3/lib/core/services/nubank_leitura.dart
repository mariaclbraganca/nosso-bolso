part of 'nubank_notification_service.dart';

/// Usa Gemini para extrair valor e estabelecimento de textos que o regex não capturou.
Future<Map<String, dynamic>?> _parsearComGemini(String texto) async {
  try {
    final body = {
      'contents': [
        {
          'parts': [
            {
              'text': '''Extraia o valor em reais e o nome do estabelecimento desta notificação financeira do Nubank.
O texto pode estar truncado pelo Android (terminando com "..." ou "par...").

Notificação: "$texto"

Responda SOMENTE com JSON, sem markdown:
{"valor": 120.50, "estabelecimento": "Posto Exemplo"}

Regras:
- valor: número decimal com ponto (não vírgula)
- estabelecimento: nome limpo em Title Case, sem "para o cartão", sem "..."
- Se não for uma compra ou Pix, responda: {"valor": null, "estabelecimento": null}'''
            }
          ]
        }
      ],
      'generationConfig': {'temperature': 0.0},
    };

    final resp = await GeminiKeyService.post(body, timeout: const Duration(seconds: 15));
    if (resp.statusCode != 200) return null;

    final data = jsonDecode(resp.body) as Map<String, dynamic>;
    final text = data['candidates']?[0]?['content']?['parts']?[0]?['text'] as String?;
    if (text == null) return null;

    final jsonStr = geminiExtrairJson(text);
    final parsed = jsonDecode(jsonStr) as Map<String, dynamic>;

    final valorRaw = parsed['valor'];
    final estabRaw = parsed['estabelecimento'] as String?;

    if (valorRaw == null || estabRaw == null) return null;

    final valor = (valorRaw as num).toDouble();
    if (valor <= 0) return null;

    return {'valor': valor, 'estabelecimento': _limparNome(estabRaw)};
  } catch (e) {
    debugPrint('[Nubank] Erro no fallback Gemini: $e');
    return null;
  }
}

double? _parseValor(String raw) {
  final v = parseMoeda(raw);
  return v > 0 ? v : null;
}

String _limparNome(String raw) {
  return raw
      .trim()
      .replaceAll(RegExp(r'[.]{2,}'), '') // remove "..."
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim()
      .split(' ')
      .map((w) => w.isEmpty ? '' : w[0].toUpperCase() + w.substring(1).toLowerCase())
      .join(' ');
}
