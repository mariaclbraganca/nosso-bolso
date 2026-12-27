import 'package:flutter/foundation.dart';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'app_navigator.dart';

// ── IDs fixos por tipo de notificação ────────────────────────────────────────
class _NId {
  static const cafeManhaLembrete   = 1;
  static const almocoLembrete      = 2;
  static const lancheLembrete      = 3;
  static const jantarLembrete      = 4;
  static const streakLembrete      = 5;
  static const hidratacaoLembrete  = 6;
  static const resumoFinanceiro    = 7;
  static const contaVencimento     = 100; // +id da conta para não colidir
  static const alarmeFechamento    = 50000; // +dia do mês (50001..50031)
}

class NotificationService {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _initialized = false;

  // ── Inicialização ──────────────────────────────────────────────────────────
  static Future<void> init() async {
    if (_initialized) return;
    tz.initializeTimeZones();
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
      case payloadFechamentoDia:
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
    }
  }

  /// App aberto (a frio) pelo alarme das 23h30 → abrir direto o fechamento.
  static Future<bool> lancadoPeloAlarme() async {
    final d = await _plugin.getNotificationAppLaunchDetails();
    return (d?.didNotificationLaunchApp ?? false) &&
        d?.notificationResponse?.payload == payloadFechamentoDia;
  }

  static bool _viuAbertura = false;

  /// App estava fechado e foi aberto por um aviso: leva ao lugar dele, uma vez.
  /// O alarme das 23h30 tem o próprio caminho.
  static Future<void> abrirPeloAviso() async {
    if (kIsWeb || _viuAbertura) return;
    _viuAbertura = true;
    try {
      final d = await _plugin.getNotificationAppLaunchDetails(), p = d?.notificationResponse?.payload ?? '';
      if (d?.didNotificationLaunchApp == true && p != payloadFechamentoDia) _abrirPor(p);
    } catch (e) {
      debugPrint('[Notification] abertura: $e'); // sem o plugin (testes)
    }
  }

  /// Alarme das 23h30: abre o lançamento com as compras a confirmar.
  static void abrirFechamentoDia() => abrirDestino(Destino.compras);

  // ── Permissão (Android 13+) ───────────────────────────────────────────────
  static Future<bool> requestPermission() async {
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (android != null) {
      final granted = await android.requestNotificationsPermission();
      return granted ?? false;
    }
    return true;
  }

  // ── Helpers internos ─────────────────────────────────────────────────────
  static AndroidNotificationDetails _androidChannel(
    String channelId,
    String channelName, {
    Importance importance = Importance.defaultImportance,
    Priority priority = Priority.defaultPriority,
    String? icon,
  }) {
    return AndroidNotificationDetails(
      channelId,
      channelName,
      importance: importance,
      priority: priority,
      icon: icon,
      playSound: true,
    );
  }

  static tz.TZDateTime _nextTime(int hour, int minute) {
    final now = tz.TZDateTime.now(tz.local);
    var dt = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (dt.isBefore(now)) dt = dt.add(const Duration(days: 1));
    return dt;
  }

  // ── Verificar se notificações estão habilitadas nas prefs ────────────────
  static Future<bool> _isEnabled(String key) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(key) ?? true; // habilitado por padrão
  }

  static Future<void> setEnabled(String key, bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(key, value);
  }

  // ─────────────────────────────────────────────────────────────────────────
  // NUTRIÇÃO
  // ─────────────────────────────────────────────────────────────────────────

  /// Agenda os 4 lembretes diários de refeição (repete todo dia no mesmo horário).
  /// Cada refeição tem a própria chave (notif_cafe, notif_almoco...): desligar
  /// uma não pode cancelar nem religar as outras.
  static Future<void> agendarLembretesRefeicao() async {
    if (!await _isEnabled('notif_refeicoes')) return;

    final slots = [
      (_NId.cafeManhaLembrete, 'notif_cafe',    7, 30, 'Café da manhã ☕',       'Hora do café! Não pule essa, tá?'),
      (_NId.almocoLembrete,    'notif_almoco', 12,  0, 'Almoço 🍽️',              'Já registrou o almoço hoje?'),
      (_NId.lancheLembrete,    'notif_lanche', 15, 30, 'Lanche da tarde 🍎',     'Um lancinho saudável agora?'),
      (_NId.jantarLembrete,    'notif_jantar', 19,  0, 'Jantar 🌙',              'Hora de registrar o jantar!'),
    ];

    for (final (id, chave, h, m, title, body) in slots) {
      if (!await _isEnabled(chave)) {
        await _plugin.cancel(id);
        continue;
      }
      await _plugin.zonedSchedule(
        id,
        title,
        body,
        _nextTime(h, m),
        NotificationDetails(
          android: _androidChannel('refeicoes', 'Lembretes de Refeição',
              importance: Importance.high),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time,
        payload: 'nutricao',
      );
    }
  }

  static Future<void> cancelarLembretesRefeicao() async {
    for (final id in [
      _NId.cafeManhaLembrete,
      _NId.almocoLembrete,
      _NId.lancheLembrete,
      _NId.jantarLembrete,
    ]) {
      await _plugin.cancel(id);
    }
  }

  /// Lembrete de streak às 20h se o usuário ainda não registrou nada hoje.
  static Future<void> agendarLembreteStreak() async {
    if (!await _isEnabled('notif_streak')) return;

    await _plugin.zonedSchedule(
      _NId.streakLembrete,
      'Seu streak tá em risco! 🔥',
      'Você ainda não registrou nenhuma refeição hoje. Não deixa a sequência quebrar!',
      _nextTime(20, 0),
      NotificationDetails(
        android: _androidChannel('streak', 'Streak',
            importance: Importance.high, priority: Priority.high),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
      payload: 'nutricao',
    );
  }

  /// Cancela o lembrete de streak (chamar quando o usuário já registrou hoje).
  static Future<void> cancelarLembreteStreak() async {
    await _plugin.cancel(_NId.streakLembrete);
    // Reagendar para amanhã
    if (await _isEnabled('notif_streak')) agendarLembreteStreak();
  }

  /// Lembrete de hidratação — dispara uma vez, não repete automaticamente.
  static Future<void> notificarHidratacao() async {
    if (kIsWeb) return; // sem notificações na web
    if (!await _isEnabled('notif_hidratacao')) return;

    await _plugin.show(
      _NId.hidratacaoLembrete,
      'Beba água! 💧',
      'Você já bebeu água hoje? Manter-se hidratado(a) melhora o humor e a energia.',
      NotificationDetails(
        android: _androidChannel('hidratacao', 'Hidratação'),
      ),
      payload: 'nutricao',
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // FINANCEIRO
  // ─────────────────────────────────────────────────────────────────────────

  /// Resumo financeiro toda segunda-feira às 9h.
  static Future<void> agendarResumoFinanceiro() async {
    if (kIsWeb) return; // sem notificações na web
    if (!await _isEnabled('notif_financeiro')) return;

    final now = tz.TZDateTime.now(tz.local);
    // Próxima segunda-feira às 9h
    var dt = tz.TZDateTime(tz.local, now.year, now.month, now.day, 9, 0);
    while (dt.weekday != DateTime.monday || dt.isBefore(now)) {
      dt = dt.add(const Duration(days: 1));
    }

    await _plugin.zonedSchedule(
      _NId.resumoFinanceiro,
      'Semana nova, dinheiro organizado 💰',
      'Confira como estão suas categorias esta semana.',
      dt,
      NotificationDetails(
        android: _androidChannel('financeiro', 'Resumo Financeiro'),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
      payload: 'financeiro',
    );
  }

  /// Alerta de conta próxima do vencimento.
  static Future<void> cancelarResumoFinanceiro() =>
      _plugin.cancel(_NId.resumoFinanceiro);

  static Future<void> agendarAlertaConta({
    required int contaId,
    required String nomeConta,
    required double valor,
    required DateTime vencimento,
    int diasAntes = 2,
  }) async {
    if (kIsWeb) return; // sem notificações na web
    if (!await _isEnabled('notif_contas')) return;

    final alertaEm = vencimento.subtract(Duration(days: diasAntes));
    if (alertaEm.isBefore(DateTime.now())) return;

    final tz.TZDateTime tzAlerta = tz.TZDateTime(
      tz.local,
      alertaEm.year, alertaEm.month, alertaEm.day, 9, 0,
    );

    final valorFmt = 'R\$ ${valor.toStringAsFixed(2).replaceAll('.', ',')}';

    await _plugin.zonedSchedule(
      _NId.contaVencimento + contaId,
      'Conta vence em $diasAntes dias ⚠️',
      '$nomeConta — $valorFmt',
      tzAlerta,
      NotificationDetails(
        android: _androidChannel('contas', 'Contas a Pagar',
            importance: Importance.high),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      payload: 'financeiro',
    );
  }

  static Future<void> cancelarAlertaConta(int contaId) async {
    if (kIsWeb) return; // sem notificações na web
    await _plugin.cancel(_NId.contaVencimento + contaId);
  }

  /// Agenda alertas para todos os fixos não pagos do mês com dia_vencimento.
  /// Regras: 2 dias antes às 9h + no dia às 9h (se ainda não pago).
  static Future<void> agendarAlertasFixos(
    List<Map<String, dynamic>> fixos,
    String mes, // formato 'YYYY-MM'
  ) async {
    if (kIsWeb) return; // sem notificações na web
    if (!await _isEnabled('notif_contas')) return;

    final partes = mes.split('-');
    if (partes.length < 2) return;
    final ano = int.tryParse(partes[0]);
    final mesNum = int.tryParse(partes[1]);
    if (ano == null || mesNum == null) return;

    for (final fixo in fixos) {
      if (fixo['pago'] == true) continue;
      final diaVenc = fixo['dia_vencimento'] as int?;
      if (diaVenc == null) continue;

      final id = fixo['id'] as String?;
      if (id == null) continue;
      // Usa hashCode do id truncado para int de notificação (evita colisão)
      final notifBase = 200 + id.hashCode.abs() % 10000;

      final nome = fixo['nome'] as String? ?? 'Gasto fixo';
      final valor = (fixo['valor'] as num?)?.toDouble() ?? 0.0;
      final valorFmt = 'R\$ ${valor.toStringAsFixed(2).replaceAll('.', ',')}';

      // Calcula datas
      try {
        final vencimento = DateTime(ano, mesNum, diaVenc);
        final antecipado = vencimento.subtract(const Duration(days: 2));
        final now = DateTime.now();

        // Aviso antecipado — 2 dias antes às 9h
        if (antecipado.isAfter(now)) {
          final tzAntec = tz.TZDateTime(
              tz.local, antecipado.year, antecipado.month, antecipado.day, 9, 0);
          await _plugin.zonedSchedule(
            notifBase,
            'Conta vence em 2 dias ⚠️',
            '$nome — $valorFmt',
            tzAntec,
            NotificationDetails(
              android: _androidChannel('contas', 'Contas a Pagar',
                  importance: Importance.high),
            ),
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            uiLocalNotificationDateInterpretation:
                UILocalNotificationDateInterpretation.absoluteTime,
            payload: 'financeiro',
          );
        }

        // Lembrete no dia — às 9h do próprio dia
        if (vencimento.isAfter(now) ||
            (vencimento.year == now.year &&
                vencimento.month == now.month &&
                vencimento.day == now.day)) {
          final tzDia = tz.TZDateTime(
              tz.local, vencimento.year, vencimento.month, vencimento.day, 9, 0);
          if (tzDia.isAfter(tz.TZDateTime.now(tz.local))) {
            await _plugin.zonedSchedule(
              notifBase + 1,
              'Conta vence hoje! 🔴',
              '$nome — $valorFmt',
              tzDia,
              NotificationDetails(
                android: _androidChannel('contas', 'Contas a Pagar',
                    importance: Importance.max, priority: Priority.high),
              ),
              androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
              uiLocalNotificationDateInterpretation:
                  UILocalNotificationDateInterpretation.absoluteTime,
              payload: 'financeiro',
            );
          }
        }
      } catch (_) {
        // Data inválida (ex: dia 31 em mês com 30 dias) — ignora
      }
    }
  }

  /// Cancela todos os alertas de fixos (chamar quando fixo é marcado como pago).
  static Future<void> cancelarAlertasFixo(String fixoId) async {
    if (kIsWeb) return; // sem notificações na web
    final base = 200 + fixoId.hashCode.abs() % 10000;
    await _plugin.cancel(base);
    await _plugin.cancel(base + 1);
  }

  // ─────────────────────────────────────────────────────────────────────────
  // ENVELOPES NEGATIVOS
  // ─────────────────────────────────────────────────────────────────────────

  /// Dispara notificação imediata quando um envelope fica com saldo negativo.
  /// IDs usados: 300 + (envelopeId.hashCode.abs() % 1000)
  static Future<void> notificarEnvelopeNegativo({
    required String envelopeId,
    required String nomeEnvelope,
    required double saldoAtual,
  }) async {
    if (kIsWeb) return; // sem notificações na web
    if (!await _isEnabled('notif_envelope_negativo')) return;
    final id = 300 + envelopeId.hashCode.abs() % 1000;
    final valorFmt =
        'R\$ ${saldoAtual.abs().toStringAsFixed(2).replaceAll('.', ',')}';
    await _plugin.show(
      id,
      'Categoria no negativo 🔴',
      '$nomeEnvelope está $valorFmt negativo',
      NotificationDetails(
        android: _androidChannel(
          'envelope_negativo',
          'Categoria negativa',
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
      payload: 'financeiro',
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // COMPRAS PENDENTES
  // ─────────────────────────────────────────────────────────────────────────

  /// Dispara notificação imediata se houver compras pendentes de confirmar.
  static Future<void> notificarComprasPendentes(int quantidade) async {
    if (kIsWeb) return; // sem notificações na web
    if (quantidade <= 0) return;
    await _plugin.show(
      8,
      'Compras pendentes 🛒',
      '$quantidade compra${quantidade > 1 ? 's' : ''} aguardando confirmação no app.',
      NotificationDetails(
        android: _androidChannel('compras_pendentes', 'Compras Pendentes',
            importance: Importance.defaultImportance),
      ),
      payload: 'financeiro',
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // ASTRIX — celebração instantânea
  // ─────────────────────────────────────────────────────────────────────────

  static Future<void> notificarCelebracao(String titulo, String corpo) async {
    if (kIsWeb) return; // sem notificações na web
    await _plugin.show(
      0,
      titulo,
      corpo,
      NotificationDetails(
        android: _androidChannel('astrix', 'Astrix 🦄',
            importance: Importance.high, priority: Priority.high),
      ),
    );
  }


  // ─────────────────────────────────────────────────────────────────────────
  // FECHAMENTO DO DIA — alarme das 23h30 (toca e vibra até alguém abrir)
  // ─────────────────────────────────────────────────────────────────────────

  static const payloadFechamentoDia = 'fechamento_dia';
  static const _diasAgendados = 14; // se ninguém abrir o app, ainda toca por 2 semanas

  static int _idAlarme(DateTime d) => _NId.alarmeFechamento + d.day;

  /// Pede (uma vez) as permissões de alarme exato e de tela cheia (Android 14+).
  /// null quando a plataforma não informa (fora do Android).
  static Future<bool?> notificacoesPermitidas() async {
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    return android?.areNotificationsEnabled();
  }

  static Future<bool?> alarmesExatosPermitidos() async {
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    return android?.canScheduleExactNotifications();
  }

  static Future<void> pedirPermissoesAlarme() async {
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (android == null) return;
    await android.requestNotificationsPermission();
    await android.requestExactAlarmsPermission();
    await android.requestFullScreenIntentPermission();
  }

  /// Agenda o alarme das 23h30 para os próximos dias. Chamado na abertura do
  /// app e após fechar o dia — [hojeFechado] pula o alarme de hoje.
  static Future<void> agendarAlarmeFechamento({bool hojeFechado = false}) async {
    for (var dia = 1; dia <= 31; dia++) {
      await _plugin.cancel(_NId.alarmeFechamento + dia);
    }
    if (!await _isEnabled('notif_fechamento_dia')) return;

    final now = tz.TZDateTime.now(tz.local);
    var dt = tz.TZDateTime(tz.local, now.year, now.month, now.day, 23, 30);
    if (hojeFechado || dt.isBefore(now)) dt = dt.add(const Duration(days: 1));

    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        'fechamento_dia_v1',
        'Fechamento do dia (alarme)',
        channelDescription: 'Alarme das 23h30 para fechar o dia da família',
        importance: Importance.max,
        priority: Priority.max,
        category: AndroidNotificationCategory.alarm,
        fullScreenIntent: true,
        audioAttributesUsage: AudioAttributesUsage.alarm,
        sound: const UriAndroidNotificationSound('content://settings/system/alarm_alert'),
        playSound: true,
        enableVibration: true,
        vibrationPattern: Int64List.fromList([0, 1000, 500, 1000, 500, 1000]),
        additionalFlags: Int32List.fromList([4]), // FLAG_INSISTENT: repete som até interagir
        ongoing: true,
        autoCancel: false,
        visibility: NotificationVisibility.public,
        actions: const [
          AndroidNotificationAction('resolver', 'Resolver agora', showsUserInterface: true),
        ],
      ),
    );

    for (var i = 0; i < _diasAgendados; i++) {
      final quando = dt.add(Duration(days: i));
      await _plugin.zonedSchedule(
        _idAlarme(quando),
        'Fechamento do dia 🌙',
        'Hora de conferir os gastos da família e fechar o dia.',
        quando,
        details,
        androidScheduleMode: AndroidScheduleMode.alarmClock,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        payload: payloadFechamentoDia,
      );
    }
  }

  /// Para o alarme que está tocando agora (ao abrir a tela de fechamento).
  /// Cancela só o que está na bandeja — os próximos agendados continuam.
  static Future<void> silenciarAlarmeAtivo() async {
    final ativas = await _plugin.getActiveNotifications();
    for (final n in ativas) {
      final id = n.id ?? 0;
      if (id > _NId.alarmeFechamento && id <= _NId.alarmeFechamento + 31) {
        await _plugin.cancel(id);
      }
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Cancelar tudo
  // ─────────────────────────────────────────────────────────────────────────
  static Future<void> cancelarTodos() => _plugin.cancelAll();

  /// Agenda todas as notificações padrão de uma vez.
  static Future<void> agendarTodas() async {
    await agendarLembretesRefeicao();
    await agendarLembreteStreak();
    await agendarResumoFinanceiro();
    await agendarAlarmeFechamento();
  }
}
