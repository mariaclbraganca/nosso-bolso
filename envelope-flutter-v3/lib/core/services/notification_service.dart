import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'alarme_fechamento.dart';
import 'alarme_reuniao.dart';
import 'app_navigator.dart';
import 'avisos_dinheiro.dart';
import 'avisos_refeicao.dart';
import 'lembrete_registro.dart';

/// Abre o app no lugar certo quando alguém toca em um aviso, e cuida das
/// permissões. Cada aviso mora no arquivo do seu assunto.
class NotificationService {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _initialized = false;

  // ── Inicialização ──────────────────────────────────────────────────────────
  static Future<void> init() async {
    if (_initialized) return;
    tzdata.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('America/Sao_Paulo'));

    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    await _plugin.initialize(
      const InitializationSettings(android: android, iOS: ios),
      onDidReceiveNotificationResponse: _onTap,
    );

    _initialized = true;
  }

  static void _onTap(NotificationResponse r) {
    final payload = r.payload ?? '';
    debugPrint('[Notification] tapped: $payload');
    _abrirPor(payload);
  }

  static void _abrirPor(String payload) {
    switch (payload) {
      case AlarmeFechamento.abre:
        abrirFechamentoDia();
      case 'financeiro':
        abrirDestino(Destino.extrato);
      case 'nutricao':
        abrirDestino(Destino.alimentacao);
      case 'comer':
        abrirDestino(Destino.comer);
      case 'cozinhar':
        abrirDestino(Destino.cozinhar);
      case 'contas':
        abrirDestino(Destino.contas);
      case 'mente':
        abrirDestino(Destino.mente);
      case 'exercicios':
        abrirDestino(Destino.exercicios);
      case AlarmeReuniao.abre:
        abrirDestino(Destino.reuniao);
      case 'guia':
        abrirDestino(Destino.guia);
      case 'vespera':
        abrirDestino(Destino.vespera);
    }
  }

  /// App aberto (a frio) pelo alarme das 23h30 → abrir direto o fechamento.
  static Future<bool> lancadoPeloAlarme() async {
    final d = await _plugin.getNotificationAppLaunchDetails();
    return (d?.didNotificationLaunchApp ?? false) &&
        d?.notificationResponse?.payload == AlarmeFechamento.abre;
  }

  static bool _viuAbertura = false;

  /// App estava fechado e foi aberto por um aviso: leva ao lugar dele, uma vez.
  /// O alarme das 23h30 tem o próprio caminho.
  static Future<void> abrirPeloAviso() async {
    if (kIsWeb || _viuAbertura) return;
    _viuAbertura = true;
    try {
      final d = await _plugin.getNotificationAppLaunchDetails(), p = d?.notificationResponse?.payload ?? '';
      if (d?.didNotificationLaunchApp == true && p != AlarmeFechamento.abre) _abrirPor(p);
    } catch (e) {
      debugPrint('[Notification] abertura: $e'); // sem o plugin (testes)
    }
  }

  /// Alarme das 23h30: abre o lançamento com as compras a confirmar.
  static void abrirFechamentoDia() => abrirDestino(Destino.compras);

  static AndroidFlutterLocalNotificationsPlugin? get _android => _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  static Future<bool?> notificacoesPermitidas() async => _android?.areNotificationsEnabled();
  static Future<bool?> alarmesExatosPermitidos() async => _android?.canScheduleExactNotifications();

  /// Alarme na hora certa e com a tela apagada (Android 14+).
  static Future<void> pedirPermissoesAlarme() async {
    final a = _android;
    if (a == null) return;
    await a.requestNotificationsPermission();
    await a.requestExactAlarmsPermission();
    await a.requestFullScreenIntentPermission();
  }

  /// O que não depende de nenhuma tela aberta.
  static Future<void> agendarTodas() async {
    await AvisosRefeicao.agendar();
    await LembreteRegistro.agendar();
    await AvisosDinheiro.agendarResumo();
    await AlarmeFechamento.agendar();
    await AlarmeReuniao.agendar();
  }
}
