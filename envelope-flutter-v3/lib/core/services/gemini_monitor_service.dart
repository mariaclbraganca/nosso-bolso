import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../constants.dart';
import 'bcb_service.dart';
import 'gemini_key_service.dart';

part 'gemini_monitor_modelos.dart';
part 'gemini_monitor_contexto.dart';
part 'gemini_monitor_prompt.dart';

// ── Chave de cache ────────────────────────────────────────────────────────────

const _cacheKey = 'monitor_ia_cache';
const _cacheTimeKey = 'monitor_ia_cache_time';
const _cacheDuration = Duration(hours: 24);

class GeminiMonitorService {
  // ── Cache ──────────────────────────────────────────────────────────────────

  static Future<MonitorAnalise?> carregarCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final timeStr = prefs.getString(_cacheTimeKey);
      if (timeStr == null) return null;
      final cacheTime = DateTime.parse(timeStr);
      if (DateTime.now().difference(cacheTime) > _cacheDuration) return null;
      final json = prefs.getString(_cacheKey);
      if (json == null) return null;
      final data = jsonDecode(json) as Map<String, dynamic>;
      return MonitorAnalise.fromJson(data, cacheTime);
    } catch (_) {
      return null;
    }
  }

  static Future<void> _salvarCache(MonitorAnalise analise) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_cacheKey, jsonEncode(analise.toJson()));
      await prefs.setString(_cacheTimeKey, analise.geradoEm.toIso8601String());
    } catch (e) {
      debugPrint('MonitorIA: erro ao salvar cache: $e');
    }
  }

  static Future<void> limparCache() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_cacheKey);
    await prefs.remove(_cacheTimeKey);
  }

  // ── Coleta de dados ───────────────────────────────────────────────────────

  static Future<MonitorAnalise> analisar({
    required String familiaId,
    required List<Map<String, dynamic>> envelopes,
    required List<Map<String, dynamic>> fixosMesAtual,
    List<({String mes, double total})> evolucaoPatrimonio = const [],
    bool forcarAtualizacao = false,
  }) async {
    // Tenta cache primeiro
    if (!forcarAtualizacao) {
      final cached = await carregarCache();
      if (cached != null) return cached;
    }

    // Busca transações dos últimos 3 meses
    final agora = DateTime.now();
    final tresAtras = DateTime(agora.year, agora.month - 3, 1);
    final dataInicio = '${tresAtras.year}-${tresAtras.month.toString().padLeft(2, '0')}-01';
    final mesAtras3 = '${tresAtras.year}-${tresAtras.month.toString().padLeft(2, '0')}';

    List<Map<String, dynamic>> transacoes = [];
    try {
      final rows = await supabase
          .from('transacoes')
          .select('tipo, valor, data, envelope_id, descricao')
          .eq('familia_id', familiaId)
          .isFilter('deleted_at', null)
          .gte('data', dataInicio)
          .order('data', ascending: false)
          .limit(500);
      transacoes = List<Map<String, dynamic>>.from(rows);
    } catch (e) {
      debugPrint('MonitorIA: erro ao buscar transações: $e');
    }

    // Busca gastos fixos dos últimos 3 meses para complementar o histórico
    List<Map<String, dynamic>> fixosHistorico = [];
    try {
      final rows = await supabase
          .from('gastos_fixos')
          .select('nome, valor, mes, pago')
          .eq('familia_id', familiaId)
          .isFilter('deleted_at', null)
          .gte('mes', mesAtras3)
          .order('mes', ascending: false);
      fixosHistorico = List<Map<String, dynamic>>.from(rows);
    } catch (e) {
      debugPrint('MonitorIA: erro ao buscar fixos histórico: $e');
    }

    // Taxas do BCB para contexto
    final taxas = await BcbService.buscar();

    // Monta contexto agregado por mês e envelope
    final contexto = _montarContexto(
      transacoes: transacoes,
      envelopes: envelopes,
      fixos: fixosMesAtual,
      fixosHistorico: fixosHistorico,
      taxas: taxas,
      agora: agora,
    );

    final prompt = _montarPrompt(contexto, agora, taxas, evolucaoPatrimonio);

    final body = {
      'contents': [
        {'parts': [{'text': prompt}]}
      ],
      'generationConfig': {'temperature': 0.2},
    };

    final http.Response resp;
    try {
      resp = await GeminiKeyService.post(body, timeout: const Duration(seconds: 60));
    } on GeminiSemChaveException catch (e) {
      throw Exception(e.toString());
    } on GeminiCotaEsgotadaException catch (e) {
      throw Exception(e.toString());
    }

    if (resp.statusCode != 200) {
      final preview = resp.body.length > 200 ? resp.body.substring(0, 200) : resp.body;
      throw Exception('Gemini HTTP ${resp.statusCode}: $preview');
    }

    final data = jsonDecode(resp.body) as Map<String, dynamic>;
    final text = data['candidates'][0]['content']['parts'][0]['text'] as String;
    final json = jsonDecode(geminiExtrairJson(text)) as Map<String, dynamic>;
    final analise = MonitorAnalise.fromJson(json, DateTime.now());

    await _salvarCache(analise);
    await _salvarNoSupabase(familiaId, analise); // cópia no servidor (histórico)
    return analise;
  }

  /// Salva o relatório no Supabase (além do cache local) — permite consultar o
  /// último relatório fora do dispositivo. Best-effort: não derruba o fluxo.
  static Future<void> _salvarNoSupabase(
      String familiaId, MonitorAnalise analise) async {
    try {
      await supabase.from('monitor_ia_relatorios').insert({
        'familia_id': familiaId,
        'status': analise.status,
        'titulo': analise.titulo,
        'relatorio': analise.toJson(),
        'gerado_em': analise.geradoEm.toIso8601String(),
      });
    } catch (e) {
      debugPrint('MonitorIA: erro ao salvar no Supabase: $e');
    }
  }
}
