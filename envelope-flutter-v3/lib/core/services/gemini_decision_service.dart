import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'gemini_key_service.dart';

/// Resposta de uma pergunta de escolha: a opção vencedora e a certeza (0..1).
typedef Decisao = ({String escolha, double confianca, Map<String, double> probabilidades});

/// Google Gemini Decision 2: escolhe entre opções fechadas e devolve a
/// probabilidade de cada uma (não gera texto). Toda chamada pode falhar
/// (sem chave, sem rede, modelo em prévia): devolve null e quem chama usa o
/// caminho sem IA (FALLBACK_OBRIGATORIO).
class GeminiDecisionService {
  static const _url = 'https://generativelanguage.googleapis.com/v1beta/decisions';
  static const modelo = 'gemini-decision-2';

  /// Certeza mínima para o app agir sozinho; abaixo disso, só sugere.
  static const certezaParaAgir = 0.85;

  /// Pergunta de escolha. [opcoes]: id → descrição (ids `[A-Za-z0-9_-]`).
  /// [entrada]: texto, ou blocos ({'type': 'image', 'data': base64, 'mime_type': ...}).
  static Future<Decisao?> escolher({
    required String instrucoes,
    required Map<String, String> opcoes,
    required Object entrada,
    Duration timeout = const Duration(seconds: 20),
  }) async {
    if (opcoes.length < 2) return opcoes.isEmpty ? null : (escolha: opcoes.keys.first, confianca: 1.0, probabilidades: {opcoes.keys.first: 1.0});
    final r = await _perguntar({
      'q': {'type': 'choice', 'instructions': instrucoes, 'criteria': opcoes},
    }, entrada, timeout);
    final a = r?['q'];
    if (a == null || a['choice'] == null) return null;
    final probs = {
      for (final e in ((a['probabilities'] as Map?) ?? const {}).entries) e.key.toString(): (e.value as num).toDouble(),
    };
    return (escolha: a['choice'] as String, confianca: (a['confidence'] as num?)?.toDouble() ?? 0, probabilidades: probs);
  }

  /// Várias perguntas de escolha sobre a mesma entrada, numa chamada só.
  /// [perguntas]: id da pergunta → instrução. Devolve id → decisão.
  static Future<Map<String, Decisao>> escolherCada({
    required Map<String, String> perguntas,
    required Map<String, String> opcoes,
    required Object entrada,
  }) async {
    final r = await _perguntar({
      for (final e in perguntas.entries) e.key: {'type': 'choice', 'instructions': e.value, 'criteria': opcoes},
    }, entrada, const Duration(seconds: 40));
    final saida = <String, Decisao>{};
    for (final id in perguntas.keys) {
      final a = r?[id];
      if (a is! Map || a['choice'] == null) continue;
      saida[id] = (escolha: a['choice'] as String, confianca: (a['confidence'] as num?)?.toDouble() ?? 0, probabilidades: const {});
    }
    return saida;
  }

  /// Pergunta de sim/não: probabilidade de "sim" (null = sem resposta).
  static Future<double?> simOuNao({required String instrucoes, required Object entrada}) async {
    final r = await _perguntar({
      'q': {'type': 'noul', 'instructions': instrucoes},
    }, entrada, const Duration(seconds: 20));
    return (r?['q']?['noul'] as num?)?.toDouble();
  }

  static Future<Map<String, dynamic>?> _perguntar(Map<String, dynamic> perguntas, Object entrada, Duration timeout) async {
    try {
      final chaves = await GeminiKeyService.buscarChaves();
      for (final chave in chaves) {
        final resp = await http
            .post(
              Uri.parse(_url),
              headers: {'Content-Type': 'application/json', 'x-goog-api-key': chave},
              body: jsonEncode({'model': modelo, 'input': entrada, 'questions': perguntas}),
            )
            .timeout(timeout);
        if (resp.statusCode == 429) continue;
        if (resp.statusCode != 200) {
          debugPrint('GeminiDecision: HTTP ${resp.statusCode} ${resp.body.length > 300 ? resp.body.substring(0, 300) : resp.body}');
          return null;
        }
        return ((jsonDecode(resp.body) as Map)['answers'] as Map?)?.cast<String, dynamic>();
      }
    } catch (e) {
      debugPrint('GeminiDecision: $e');
    }
    return null;
  }

  /// Transforma um texto livre (nome de envelope, de conta) num id aceito
  /// pela API, sem repetir.
  static Map<String, String> idsPara(List<String> nomes) {
    final ids = <String, String>{};
    for (final n in nomes) {
      var base = n
          .toLowerCase()
          .replaceAll(RegExp('[áàãâ]'), 'a')
          .replaceAll(RegExp('[éê]'), 'e')
          .replaceAll('í', 'i')
          .replaceAll(RegExp('[óôõ]'), 'o')
          .replaceAll('ú', 'u')
          .replaceAll('ç', 'c')
          .replaceAll(RegExp('[^a-z0-9]+'), '_')
          .replaceAll(RegExp(r'^_+|_+$'), '');
      if (base.isEmpty) base = 'opcao';
      if (base.length > 60) base = base.substring(0, 60);
      var id = base;
      for (var i = 2; ids.containsKey(id); i++) {
        id = '${base}_$i';
      }
      ids[id] = n;
    }
    return ids;
  }
}
