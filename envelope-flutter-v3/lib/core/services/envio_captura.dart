import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'api_service.dart';
import 'notificacao_fila_service.dart';

/// Envia ao servidor o que foi lido de uma notificação. Sem sessão, sem rede
/// ou com o servidor dormindo, guarda na fila e manda depois: nada se perde.
Future<void> enviarCaptura(String endpoint, Map<String, dynamic> dados) async {
  try {
    // Em background o Supabase pode não existir neste isolate — acessar
    // .client lança LateInitializationError. Protege e trata como sem sessão.
    Session? session;
    try {
      session = Supabase.instance.client.auth.currentSession;
    } catch (_) {
      session = null;
    }
    if (session == null) return await NotificacaoFilaService.enfileirar(endpoint, dados);

    // Caminho rápido: metadata da sessão; sem ele, a tabela de usuários.
    String familiaId = session.user.userMetadata?['familia_id'] as String? ?? '';
    if (familiaId.isEmpty) {
      final row = await Supabase.instance.client.from('usuarios').select('familia_id').eq('id', session.user.id).maybeSingle();
      familiaId = row?['familia_id'] as String? ?? '';
    }
    if (familiaId.isEmpty) return await NotificacaoFilaService.enfileirar(endpoint, dados);

    final body = {...dados, 'familia_id': familiaId, 'usuario_id': session.user.id};
    final resp = await http
        .post(Uri.parse('${ApiService.baseUrl}$endpoint'), headers: ApiService.authHeaders(json: true), body: jsonEncode(body))
        .timeout(const Duration(seconds: 20));

    if (resp.statusCode == 201 || resp.statusCode == 200) {
      debugPrint('[Captura] Processado: $endpoint');
      await NotificacaoFilaService.flush(); // drena fila acumulada
    } else if (resp.statusCode >= 500 || const {401, 408, 429}.contains(resp.statusCode)) {
      await NotificacaoFilaService.enfileirar(endpoint, body); // falha passageira
    } else {
      await Sentry.captureMessage('[Nubank] API retornou ${resp.statusCode}',
          level: SentryLevel.error, withScope: (s) => s.setContexts('info', {'body': resp.body, 'endpoint': endpoint}));
    }
  } catch (e, st) {
    debugPrint('[Captura] Erro ao enviar, enfileirando: $e');
    await NotificacaoFilaService.enfileirar(endpoint, dados);
    await Sentry.captureException(e, stackTrace: st);
  }
}
