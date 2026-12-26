import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Marca no celular os convites do dia, vindos da Sweet.
class ConviteTreinoService {
  static const _base = 7600, _canal = 'cuidar_convite';
  static final _plugin = FlutterLocalNotificationsPlugin();
  static String? _ultimo;
  static Future<void> _fila = Future.value();

  static Future<void> sincronizar(List<DateTime> horas, String texto) {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return Future.value();
    final marca = '$horas $texto';
    if (marca == _ultimo) return Future.value();
    _ultimo = marca;
    return _fila = _fila.then((_) => _aplicar(horas, texto)).catchError((Object e) {
      _ultimo = null;
      debugPrint('[Treino] convite: $e');
    });
  }

  static Future<void> _aplicar(List<DateTime> horas, String texto) async {
    await Future.wait([for (var i = 0; i < 3; i++) _plugin.cancel(_base + i)]);
    if (horas.isEmpty) return;
    tzdata.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('America/Sao_Paulo'));
    await _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()?.requestNotificationsPermission();
    for (final (i, h) in horas.take(3).indexed) {
      await _plugin.zonedSchedule(
        _base + i, 'Sweet', texto, tz.TZDateTime.from(h, tz.local),
        const NotificationDetails(android: AndroidNotificationDetails(_canal, 'Convite do dia', importance: Importance.defaultImportance)),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
        payload: 'exercicios',
      );
    }
  }
}
