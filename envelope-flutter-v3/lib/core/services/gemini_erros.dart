part of 'gemini_key_service.dart';

/// Extrai JSON puro de uma resposta que pode vir com markdown (```json ... ```)
String geminiExtrairJson(String text) {
  final t = text.trim();
  // Remove bloco markdown ```json ... ``` ou ``` ... ```
  final re = RegExp(r'```(?:json)?\s*([\s\S]*?)```');
  final match = re.firstMatch(t);
  if (match != null) return match.group(1)!.trim();
  return t;
}

class GeminiSemChaveException implements Exception {
  @override
  String toString() =>
      'Chave Gemini não configurada. Configure em Configurações → IA.';
}

class GeminiCotaEsgotadaException implements Exception {
  final http.Response? ultimaResposta;
  const GeminiCotaEsgotadaException([this.ultimaResposta]);
  @override
  String toString() =>
      'Cota de todas as chaves Gemini esgotada. Tente novamente amanhã.';
}

class GeminiException implements Exception {
  final int statusCode;
  final String body;
  const GeminiException(this.statusCode, this.body);
  @override
  String toString() => 'Gemini HTTP $statusCode: $body';
}
