import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../constants.dart';

part 'gemini_key_guarda.dart';
part 'gemini_erros.dart';

/// Centraliza leitura e rotação de chaves Gemini.
/// Mantém 3 slots (ia_gemini_key_1..3).
/// Em uma chamada POST, tenta cada chave em sequência;
/// se a resposta for 429 passa para a próxima.
class GeminiKeyService {
  static const _model = 'gemini-2.5-flash';
  static const _baseUrl =
      'https://generativelanguage.googleapis.com/v1/models/$_model:generateContent';

  /// Testa se uma chave Gemini é válida fazendo uma chamada mínima ao modelo.
  /// Retorna true só se a API aceitar a chave (HTTP 200). Timeout curto para
  /// não travar a UI. Não lança — devolve false em qualquer falha.
  static Future<bool> validarChave(String chave) async {
    if (chave.trim().isEmpty) return false;
    try {
      final resp = await http
          .post(
            Uri.parse('$_baseUrl?key=${chave.trim()}'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'contents': [
                {'parts': [{'text': 'ping'}]}
              ],
              'generationConfig': {'maxOutputTokens': 1},
            }),
          )
          .timeout(const Duration(seconds: 12));
      return resp.statusCode == 200;
    } catch (e) {
      debugPrint('GeminiKey: falha ao validar chave: $e');
      return false;
    }
  }

  /// Limpa as chaves Gemini do dispositivo (chamar no logout — outro usuário
  /// no mesmo aparelho não deve herdar as chaves da conta anterior).
  static Future<void> limparCacheLocal() async {
    try {
      for (final k in [..._prefixos, _legacyKey]) {
        await _secure.delete(key: k);
      }
    } catch (e) {
      debugPrint('GeminiKey: erro ao limpar cache local: $e');
    }
  }

  // ── Leitura de chaves ──────────────────────────────────────────────────────

  /// Retorna lista de chaves válidas (não vazias), combinando slots novos + legada.
  static Future<List<String>> buscarChaves() async {
    await _migrarSePreciso();
    final chaves = <String>[];

    try {
      // Slots numerados (fonte primária) — secure storage
      for (final k in _prefixos) {
        final v = await _secure.read(key: k) ?? '';
        if (v.isNotEmpty) chaves.add(v);
      }

      // Legada (compatibilidade — se não duplicada)
      if (chaves.isEmpty) {
        final v = await _secure.read(key: _legacyKey) ?? '';
        if (v.isNotEmpty) chaves.add(v);
      }
    } catch (e) {
      debugPrint('GeminiKey: erro secure storage: $e');
    }

    // Fallback: Supabase
    if (chaves.isEmpty) {
      chaves.addAll(await _buscarChavesSupabase());
    }

    debugPrint('GeminiKey: ${chaves.length} chave(s) disponível(is)');
    return chaves;
  }

  // ── POST com rotação automática ────────────────────────────────────────────

  /// Faz um POST Gemini tentando cada chave em sequência.
  /// Lança [GeminiSemChaveException] se não houver chaves.
  /// Lança [GeminiCotaEsgotadaException] se todas retornarem 429.
  /// Lança [GeminiException] para outros erros HTTP.
  static Future<http.Response> post(
    Map<String, dynamic> body, {
    Duration timeout = const Duration(seconds: 90),
  }) async {
    final chaves = await buscarChaves();
    if (chaves.isEmpty) {
      throw GeminiSemChaveException();
    }

    http.Response? ultimaResposta;
    for (var i = 0; i < chaves.length; i++) {
      final chave = chaves[i];
      final uri = Uri.parse('$_baseUrl?key=$chave');

      try {
        final resp = await http
            .post(
              uri,
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode(body),
            )
            .timeout(timeout);

        if (resp.statusCode == 429) {
          debugPrint('GeminiKey: chave ${i + 1} com cota esgotada (429) — '
              '${i + 1 < chaves.length ? "tentando próxima" : "sem mais chaves"}');
          ultimaResposta = resp;
          continue; // tenta a próxima
        }

        return resp; // qualquer outro status (200, 400, 500…) encerra o loop
      } catch (e) {
        debugPrint('GeminiKey: erro na chave ${i + 1}: $e');
        rethrow;
      }
    }

    // Todas as chaves retornaram 429
    throw GeminiCotaEsgotadaException(ultimaResposta);
  }

  // ── Persistência de chaves ─────────────────────────────────────────────────

  static Future<void> salvarChaves(List<String> chaves) async {
    for (var i = 0; i < _prefixos.length; i++) {
      final v = i < chaves.length ? chaves[i].trim() : '';
      if (v.isNotEmpty) {
        await _secure.write(key: _prefixos[i], value: v);
      } else {
        await _secure.delete(key: _prefixos[i]);
      }
    }
    // Atualiza legada com a primeira chave para não quebrar integrações antigas
    if (chaves.isNotEmpty && chaves[0].trim().isNotEmpty) {
      await _secure.write(key: _legacyKey, value: chaves[0].trim());
    } else {
      await _secure.delete(key: _legacyKey);
    }
  }

  static Future<List<String>> carregarChavesSalvas() async {
    await _migrarSePreciso();
    final resultado = <String>[];
    for (final k in _prefixos) {
      resultado.add(await _secure.read(key: k) ?? '');
    }
    // Se todos os slots novos estão vazios, tenta a legada no slot 1
    if (resultado.every((v) => v.isEmpty)) {
      resultado[0] = await _secure.read(key: _legacyKey) ?? '';
    }
    return resultado;
  }
}
