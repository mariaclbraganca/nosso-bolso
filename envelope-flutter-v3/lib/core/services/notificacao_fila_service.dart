import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'api_service.dart';
import 'sino_familia.dart';

/// Quem está mandando a captura.
typedef Remetente = ({String familiaId, String usuarioId});

/// Fila no celular das notificações financeiras capturadas. Toda captura passa
/// por aqui e só sai quando o servidor responde.
///
/// O app aberto e o ouvinte em segundo plano guardam cópias separadas da
/// memória do celular: por isso toda leitura começa com `reload()`. Sem ele, o
/// app aberto não enxerga o que chegou com ele fechado, e a compra só sobe
/// quando o app é reiniciado.
class NotificacaoFilaService {
  static const _key = 'fila_notificacoes_pendentes';
  static const _maxItens = 100; // teto de segurança
  static const _maxTentativas = 5;

  /// O servidor pode levar perto de um minuto para acordar.
  static const _espera = Duration(seconds: 75);

  static Future<bool>? _emCurso;
  static bool _repetir = false;
  static Timer? _nova;
  static int _tentativas = 0;

  /// Trocados nos testes.
  @visibleForTesting
  static Future<Remetente?> Function() remetente = _remetenteDaSessao;
  @visibleForTesting
  static Future<int> Function(String endpoint, Map<String, dynamic> body) enviar = _enviarHttp;
  @visibleForTesting
  static Duration pausa = const Duration(seconds: 30);

  static Future<List<String>> _ler(SharedPreferences prefs) async {
    await prefs.reload();
    return [...?prefs.getStringList(_key)];
  }

  static Future<void> enfileirar(String endpoint, Map<String, dynamic> body) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final fila = await _ler(prefs)..add(jsonEncode({'endpoint': endpoint, 'body': body}));
      if (fila.length > _maxItens) fila.removeRange(0, fila.length - _maxItens); // descarta os mais antigos
      await prefs.setStringList(_key, fila);
    } catch (e) {
      debugPrint('[Fila] Erro ao enfileirar: $e');
    }
  }

  /// Envia tudo que está na fila. Um envio por vez: quem chama durante outro
  /// envio espera por ele, e a fila é relida para levar o que acabou de entrar.
  static Future<void> flush() async {
    _repetir = true;
    await (_emCurso ??= _esvaziar().whenComplete(() => _emCurso = null));
  }

  static Future<bool> _esvaziar() async {
    var chegou = false, sobrou = false;
    try {
      while (_repetir) {
        _repetir = false;
        final prefs = await SharedPreferences.getInstance();
        final fila = await _ler(prefs);
        if (fila.isEmpty) break;
        final quem = await remetente();
        if (quem == null) return false; // sem login neste isolate: fica para o app aberto
        sobrou = false;
        for (final item in fila) {
          if (await _mandar(item, quem)) {
            // Relê antes de tirar: outra captura pode ter entrado durante o envio.
            await prefs.setStringList(_key, await _ler(prefs)..remove(item));
            chegou = true;
          } else {
            sobrou = true;
          }
        }
      }
    } catch (e) {
      debugPrint('[Fila] Erro no envio: $e');
      sobrou = true;
    }
    if (chegou) SinoFamilia.capturou(); // as telas mostram a compra na hora
    _agendarNova(sobrou);
    return chegou;
  }

  /// Falhou por um motivo passageiro: tenta de novo sozinho, sem esperar a
  /// pessoa sair e voltar ao app.
  static void _agendarNova(bool sobrou) {
    _nova?.cancel();
    _nova = null;
    if (!sobrou || _tentativas >= _maxTentativas) {
      _tentativas = 0;
      return;
    }
    _tentativas++;
    _nova = Timer(pausa, flush);
  }

  /// true quando o item pode sair da fila (aceito ou recusado de vez).
  static Future<bool> _mandar(String item, Remetente quem) async {
    try {
      final m = jsonDecode(item) as Map<String, dynamic>;
      final body = Map<String, dynamic>.from(m['body'] as Map);
      // Capturas feitas com o app fechado são guardadas sem estes campos.
      if ((body['familia_id'] as String? ?? '').isEmpty) body['familia_id'] = quem.familiaId;
      body.putIfAbsent('usuario_id', () => quem.usuarioId);
      final code = await enviar(m['endpoint'] as String, body);
      if (code >= 200 && code < 300) return true;
      if (code >= 500 || const {401, 408, 429}.contains(code)) return false; // passageiro
      unawaited(Sentry.captureMessage('[Captura] API recusou: $code',
          level: SentryLevel.error, withScope: (s) => s.setContexts('info', {'endpoint': m['endpoint']})));
      return true;
    } catch (e) {
      debugPrint('[Fila] Falha no envio: $e'); // sem rede ou demorou demais
      return false;
    }
  }

  static Future<int> _enviarHttp(String endpoint, Map<String, dynamic> body) async {
    final resp = await http
        .post(Uri.parse('${ApiService.baseUrl}$endpoint'),
            headers: ApiService.authHeaders(json: true), body: jsonEncode(body))
        .timeout(_espera);
    return resp.statusCode;
  }

  static Future<Remetente?> _remetenteDaSessao() async {
    final SupabaseClient cliente;
    try {
      cliente = Supabase.instance.client;
    } catch (_) {
      return null; // app fechado: o Supabase não existe neste isolate
    }
    var sessao = cliente.auth.currentSession;
    // De volta depois de um tempo parado, o login venceu: renova antes de
    // mandar, senão o servidor recusa e a compra fica esperando.
    if (sessao != null && sessao.isExpired) sessao = (await cliente.auth.refreshSession()).session;
    if (sessao == null) return null;
    var familia = sessao.user.userMetadata?['familia_id'] as String? ?? '';
    if (familia.isEmpty) {
      final row = await cliente.from('usuarios').select('familia_id').eq('id', sessao.user.id).maybeSingle();
      familia = row?['familia_id'] as String? ?? '';
    }
    return familia.isEmpty ? null : (familiaId: familia, usuarioId: sessao.user.id);
  }
}
