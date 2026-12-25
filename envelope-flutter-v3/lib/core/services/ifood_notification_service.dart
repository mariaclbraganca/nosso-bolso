import 'package:flutter/material.dart';
import 'package:flutter_notification_listener/flutter_notification_listener.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'active_notifications_service.dart';
import 'envio_captura.dart';
import 'nubank_notification_service.dart';
import 'notificacao_fila_service.dart';
import 'notificacao_vista_service.dart';
import '../utils/moeda.dart';

/// Ponto central de escuta de notificações.
/// Roteia para iFood e Nubank a partir de um único receivePort.
@pragma('vm:entry-point')
class IfoodNotificationService {
  static final _regexValor = RegExp(
    r'Compra de R\$\s*([\d.,]+) aprovada em (.+)\.',
    caseSensitive: false,
  );

  static bool _iniciado = false;

  static Future<void> init() async {
    if (_iniciado) return;
    _iniciado = true;

    await NotificationsListener.initialize(callbackHandle: _onNotificacao);

    // Reenvia notificações que ficaram na fila (offline/sessão nula) na sessão
    // anterior. Fire-and-forget — não bloqueia o init.
    NotificacaoFilaService.flush();

    NotificationsListener.receivePort?.listen((evt) {
      if (evt is NotificationEvent) _processarTodos(evt);
    });

    final temPermissao = await NotificationsListener.hasPermission ?? false;
    final running = await NotificationsListener.isRunning ?? false;

    debugPrint('[NotificationListener] permissao=$temPermissao rodando=$running');
    // Sentry só quando FALTA permissão (problema real que impede a captura).
    if (!temPermissao) {
      await Sentry.captureMessage(
        '[NotificationListener] SEM permissão de acesso a notificações',
        level: SentryLevel.warning,
        withScope: (scope) =>
            scope.setContexts('info', {'servico_rodando': running}),
      );
    }

    if (!running) {
      await NotificationsListener.startService(
        // Foreground (não background): no Android 14+/16 o serviço em background
        // tem o binder derrubado ("Closing all transactions") e os eventos não
        // cruzam a ponte para o Dart. O manifest já declara foregroundServiceType
        // specialUse + a property, então o serviço foreground é o modo correto.
        foreground: true,
        title: 'Nosso Bolso',
        description: 'Monitorando notificações financeiras',
      );
    }

    // Processa notificações que estão na bandeja e não foram capturadas pelo listener
    if (temPermissao) {
      ActiveNotificationsService.processarAtivas();
    }
  }

  /// Entry-point do ISOLATE DE BACKGROUND (app fechado). Roda sem Supabase/
  /// sessão — por isso o processamento nunca deve depender deles: captura,
  /// parseia e ENFILEIRA local (SharedPreferences). O envio real acontece
  /// quando o app abre e drena a fila. Blinda contra esquecer o app fechado.
  @pragma('vm:entry-point')
  static void _onNotificacao(NotificationEvent evt) {
    // Garante o binding p/ plugins (SharedPreferences) funcionarem no isolate.
    WidgetsFlutterBinding.ensureInitialized();
    _processarTodos(evt);
  }

  static Future<void> _processarTodos(NotificationEvent evt) async {
    // Cada um protegido: um erro num não impede o outro nem derruba o isolate.
    try {
      await _processarIfood(evt);
    } catch (e) {
      debugPrint('[iFood] erro no processamento: $e');
    }
    try {
      await NubankNotificationService.processar(evt);
    } catch (e) {
      debugPrint('[Nubank] erro no processamento: $e');
    }
  }

  static Future<void> _processarIfood(NotificationEvent evt) async {
    final pkg = evt.packageName ?? '';
    if (!pkg.contains('ifood')) return;

    // tickerText não é bloqueado por vis=PRIVATE — fonte mais confiável, igual
    // ao Nubank. Fallback: title + text.
    final ticker = (evt.raw?['tickerText'] as String?) ?? '';
    final title = evt.title ?? '';
    final body = evt.text ?? '';
    final texto = ticker.isNotEmpty ? ticker : '$title $body'.trim();

    final match = _regexValor.firstMatch(texto);
    if (match == null) {
      // Formato mudou? Registra p/ sabermos que precisa atualizar o regex —
      // só para notificações que parecem de compra (evita ruído).
      if (texto.contains(RegExp(r'R\$'))) {
        await Sentry.captureMessage(
          '[iFood] Regex não bateu — possível mudança de formato',
          level: SentryLevel.warning,
          withScope: (s) => s.setContexts('info', {'texto': texto}),
        );
      }
      return;
    }

    final valor = parseMoeda(match.group(1)!);
    if (valor <= 0) return;

    final estabelecimento = match.group(2)!.trim();
    // Horário em que o Android postou a notificação: a data da compra e a
    // identidade dela (a mesma notificação não vira duas compras).
    final postado = evt.timestamp != null && evt.timestamp! > 0
        ? DateTime.fromMillisecondsSinceEpoch(evt.timestamp!)
        : DateTime.now();
    if (await NotificacaoVistaService.jaVista(NotificacaoVistaService.chave(texto, postado))) {
      debugPrint('[iFood] Notificação já enviada, ignorada');
      return;
    }
    final hoje = postado.toIso8601String().substring(0, 10);

    debugPrint('[iFood] Capturado: $estabelecimento R\$$valor');
    await enviarCaptura('/api/v1/compras/notificacao-ifood', {
      'estabelecimento': estabelecimento,
      'valor': valor,
      'data': hoje,
      'notificado_em': postado.toIso8601String().split('.').first,
    });
  }

  static Future<bool> temPermissao() async =>
      await NotificationsListener.hasPermission ?? false;

  static Future<void> solicitarPermissao() async =>
      NotificationsListener.openPermissionSettings();
}
