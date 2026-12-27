import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// O tempo do fogão e a hora de comer, marcados no próprio celular: avisam
/// mesmo com o app fechado.
class AvisosComidaService {
  static const _idTempo = 7701, _base = 7710;
  static final _plugin = FlutterLocalNotificationsPlugin();
  static String? _ultimo;
  static Future<void> _fila = Future.value();
  static bool get _tem => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static Future<void> _marcar(int id, String titulo, String texto, DateTime hora, AndroidNotificationDetails canal, {String? abre, bool exato = false}) async {
    tzdata.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('America/Sao_Paulo'));
    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    await android?.requestNotificationsPermission();
    final podeExato = exato && (await android?.canScheduleExactNotifications() ?? false);
    await _plugin.zonedSchedule(id, titulo, texto, tz.TZDateTime.from(hora, tz.local), NotificationDetails(android: canal),
        androidScheduleMode: podeExato ? AndroidScheduleMode.exactAllowWhileIdle : AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime, payload: abre);
  }

  /// O fim do tempo de um passo; null desmarca.
  static Future<void> tempo(DateTime? ate, String texto, {required bool som}) {
    if (!_tem) return Future.value();
    return _fila = _fila.then((_) async {
      await _plugin.cancel(_idTempo);
      if (ate == null) return;
      await _marcar(_idTempo, 'Tempo da cozinha', texto, ate, exato: true, abre: 'cozinhar',
          som
              ? const AndroidNotificationDetails('cozinha_tempo', 'Tempo da cozinha', importance: Importance.max, priority: Priority.high, audioAttributesUsage: AudioAttributesUsage.alarm)
              : const AndroidNotificationDetails('cozinha_tempo_mudo', 'Tempo da cozinha, sem som', importance: Importance.high, playSound: false));
    }).catchError((Object e) => debugPrint('[Cozinha] tempo: $e'));
  }

  /// Deixa marcados só estes avisos de comer. Repetir a chamada não faz nada.
  static Future<void> refeicoes(List<({DateTime hora, String texto})> avisos) {
    if (!_tem) return Future.value();
    final marca = '$avisos';
    if (marca == _ultimo) return Future.value();
    _ultimo = marca;
    return _fila = _fila.then((_) async {
      for (var i = 0; i < 3; i++) {
        await _plugin.cancel(_base + i);
      }
      for (final (i, a) in avisos.take(3).indexed) {
        await _marcar(_base + i, 'Hora de comer', a.texto, a.hora, abre: 'comer', const AndroidNotificationDetails('hora_de_comer', 'Hora de comer', importance: Importance.high));
      }
    }).catchError((Object e) {
      _ultimo = null;
      debugPrint('[Comida] aviso: $e');
    });
  }
}
