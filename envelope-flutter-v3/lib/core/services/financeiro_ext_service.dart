import 'dart:convert';
import 'package:flutter/foundation.dart' show kReleaseMode, kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:http/http.dart' as http;
import '../constants.dart';
import 'api_service.dart' show ApiException;
import 'sino_familia.dart';

/// Extrai o `detail` de um corpo de erro do backend (formato {"detail": "..."}).
String _detailDe(String body, int status) {
  try {
    final parsed = jsonDecode(body);
    if (parsed is Map && parsed['detail'] != null) {
      final d = parsed['detail'];
      if (d is String) return d;
      if (d is List && d.isNotEmpty && d.first is Map && d.first['msg'] != null) {
        return d.first['msg'].toString();
      }
      return d.toString();
    }
  } catch (_) {}
  return 'Erro $status';
}

/// Serviço para os módulos financeiros adicionais: Contas a Pagar, Metas de Economia e Insights.
class FinanceiroExtService {
  static const String _prodUrl = 'https://nosso-bolso-api.onrender.com';

  static String get baseUrl {
    const definida = String.fromEnvironment('API_URL'); // servidor local nos testes
    if (definida.isNotEmpty) return definida;
    if (kReleaseMode) return _prodUrl;
    if (!kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS)) {
      return _prodUrl;
    }
    return 'http://localhost:8000';
  }

  static const _kTimeout    = Duration(seconds: 30);
  static const _kAiTimeout  = Duration(seconds: 90);

  static Map<String, String> _headers({bool json = false}) {
    final token = supabase.auth.currentSession?.accessToken;
    return {
      if (json) 'Content-Type': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  static Future<Map<String, dynamic>> _get(String url, {Map<String, String>? params, Duration? timeout}) async {
    final uri = Uri.parse(url).replace(queryParameters: params ?? {});
    final res = await http.get(uri, headers: _headers()).timeout(timeout ?? _kTimeout);
    if (res.statusCode == 200) return jsonDecode(res.body) as Map<String, dynamic>;
    throw ApiException(_detailDe(res.body, res.statusCode), res.statusCode);
  }

  static Future<Map<String, dynamic>> _post(String url, Map<String, dynamic> body) async {
    final res = await http.post(Uri.parse(url), headers: _headers(json: true), body: jsonEncode(body))
        .timeout(_kTimeout);
    if (res.statusCode >= 200 && res.statusCode < 300) {
      SinoFamilia.gravou();
      return jsonDecode(res.body) as Map<String, dynamic>;
    }
    throw ApiException(_detailDe(res.body, res.statusCode), res.statusCode);
  }

  static Future<Map<String, dynamic>> _patch(String url, Map<String, dynamic> body) async {
    final res = await http.patch(Uri.parse(url), headers: _headers(json: true), body: jsonEncode(body))
        .timeout(_kTimeout);
    if (res.statusCode == 200) {
      SinoFamilia.gravou();
      return jsonDecode(res.body) as Map<String, dynamic>;
    }
    throw ApiException(_detailDe(res.body, res.statusCode), res.statusCode);
  }

  static Future<void> _delete(String url) async {
    final res = await http.delete(Uri.parse(url), headers: _headers()).timeout(_kTimeout);
    if (res.statusCode != 200) throw ApiException(_detailDe(res.body, res.statusCode), res.statusCode);
    SinoFamilia.gravou();
  }

  // ── Contas a Pagar ────────────────────────────────────────────────────────

  static Future<List<Map<String, dynamic>>> getContas(
    String familiaId, {
    String? mes,
    bool incluirPagas = true,
  }) async {
    final res = await _get(
      '$baseUrl/api/v1/financeiro/contas-pagar',
      params: {
        'familia_id': familiaId,
        if (mes != null) 'mes': mes,
        'incluir_pagas': '$incluirPagas',
      },
    );
    return (res['contas'] as List).cast<Map<String, dynamic>>();
  }

  static Future<Map<String, dynamic>> criarConta(Map<String, dynamic> payload) =>
      _post('$baseUrl/api/v1/financeiro/contas-pagar', payload);

  static Future<Map<String, dynamic>> marcarPaga(String contaId, {bool pago = true}) =>
      _patch('$baseUrl/api/v1/financeiro/contas-pagar/$contaId/pagar', {'pago': pago});

  static Future<void> deletarConta(String contaId) =>
      _delete('$baseUrl/api/v1/financeiro/contas-pagar/$contaId');

  static Future<Map<String, dynamic>> getResumoContas(String familiaId, String mes) =>
      _get('$baseUrl/api/v1/financeiro/contas-pagar/resumo',
          params: {'familia_id': familiaId, 'mes': mes});

  // ── Metas de Economia ─────────────────────────────────────────────────────

  static Future<List<Map<String, dynamic>>> getMetas(String familiaId) async {
    final res = await _get('$baseUrl/api/v1/financeiro/metas-economia',
        params: {'familia_id': familiaId});
    return (res['metas'] as List).cast<Map<String, dynamic>>();
  }

  static Future<Map<String, dynamic>> criarMeta(Map<String, dynamic> payload) =>
      _post('$baseUrl/api/v1/financeiro/metas-economia', payload);

  static Future<Map<String, dynamic>> contribuirMeta(
    String metaId, {
    required double valor,
    String descricao = '',
  }) =>
      _patch('$baseUrl/api/v1/financeiro/metas-economia/$metaId/contribuir',
          {'valor': valor, 'descricao': descricao});

  static Future<void> deletarMeta(String metaId) =>
      _delete('$baseUrl/api/v1/financeiro/metas-economia/$metaId');

  // ── Astrix Insights ───────────────────────────────────────────────────────

  static Future<Map<String, dynamic>> getInsights(
    String membroId,
    String familiaId,
  ) =>
      _get(
        '$baseUrl/api/v1/saude/insights',
        params: {'membro_id': membroId, 'familia_id': familiaId},
        timeout: _kAiTimeout,
      );

  // ── Fechamento mensal e visões ────────────────────────────────────────────

  /// Visão de um mês: retrato do fechamento (histórico) ou cálculo ao vivo.
  static Future<Map<String, dynamic>> getVisaoMes(String familiaId, String mes) =>
      _get('$baseUrl/fechamento/mes/$mes', params: {'familia_id': familiaId});

  /// Visão do ano: série mensal por categoria + resumo (padrões).
  static Future<Map<String, dynamic>> getVisaoAno(String familiaId, String ano) =>
      _get('$baseUrl/fechamento/ano/$ano', params: {'familia_id': familiaId});

  /// Retrospectiva do mês: resultado do ciclo (fechou devendo X, coberto por
  /// fora). A consciência do mês — nunca expõe a reserva de emergência.
  static Future<Map<String, dynamic>> getRetrospectiva(String familiaId, String mes) =>
      _get('$baseUrl/fechamento/retrospectiva/$mes', params: {'familia_id': familiaId});

  // ── Fechamento do dia (ritual das 23h30) ───────────────────────────────────

  /// Gastos do dia da família, pendências com envelope sugerido, R$/dia e streak.
  static Future<Map<String, dynamic>> getResumoDia() => _get('$baseUrl/dia/resumo');
}
