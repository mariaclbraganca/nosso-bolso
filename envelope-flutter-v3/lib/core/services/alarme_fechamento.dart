import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'mascote_aviso.dart';

/// O alarme das 23h30 para fechar o dia: toca e vibra até alguém abrir.
class AlarmeFechamento {
  static const abre = 'fechamento_dia', chave = 'notif_fechamento_dia';
  static const _base = 50000, _dias = 14; // sem abrir o app, ainda toca por 2 semanas
  static final _plugin = FlutterLocalNotificationsPlugin();

  /// [hojeFechado] pula o alarme de hoje.
  static Future<void> agendar({bool hojeFechado = false}) async {
    for (var dia = 1; dia <= 31; dia++) {
      await _plugin.cancel(_base + dia);
    }
    if (!((await SharedPreferences.getInstance()).getBool(chave) ?? true)) return;
    final agora = DateTime.now(), hoje = DateTime(agora.year, agora.month, agora.day, 23, 30), pula = hojeFechado || hoje.isBefore(agora) ? 1 : 0;
    final canal = NotificationDetails(
      android: AndroidNotificationDetails(
        'fechamento_dia_v1', 'Fechamento do dia (alarme)',
        channelDescription: 'Alarme das 23h30 para fechar o dia da família',
        importance: Importance.max, priority: Priority.max,
        category: AndroidNotificationCategory.alarm,
        largeIcon: DrawableResourceAndroidBitmap(Mascote.geronimo.figura),
        fullScreenIntent: true,
        audioAttributesUsage: AudioAttributesUsage.alarm,
        sound: const UriAndroidNotificationSound('content://settings/system/alarm_alert'),
        vibrationPattern: vibracaoDeAlarme,
        additionalFlags: Int32List.fromList([4]), // repete até alguém tocar
        ongoing: true, autoCancel: false,
        visibility: NotificationVisibility.public,
        actions: const [AndroidNotificationAction('resolver', 'Conferir agora', showsUserInterface: true)],
      ),
    );
    for (var i = pula; i < pula + _dias; i++) {
      final d = DateTime(hoje.year, hoje.month, hoje.day + i, 23, 30);
      await _plugin.zonedSchedule(_base + d.day, Mascote.geronimo.titulo('Vamos fechar o dia?'), 'Confira os gastos de hoje.', emBrasilia(d), canal,
          androidScheduleMode: AndroidScheduleMode.alarmClock, uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime, payload: abre);
    }
  }

  /// Para só o que está tocando; os próximos continuam marcados.
  static Future<void> silenciar() async {
    for (final n in await _plugin.getActiveNotifications()) {
      final id = n.id ?? 0;
      if (id > _base && id <= _base + 31) await _plugin.cancel(id);
    }
  }
}
