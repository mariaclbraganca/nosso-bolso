import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'mascote_aviso.dart';

/// Avisos que a própria pessoa pediu, marcados no celular. Cada um tem um
/// número fixo: marcar de novo troca o anterior, nunca repete.
class AvisosViver {
  static const conta = 7720, preocupacao = 7721, compra = 7722, dormir = 7723, pausa = 7724, metade = 7725, chegada = 7726, descanso = 7729, vespera = 7731;

  /// Trocas de ritmo durante um passeio: números seguidos a partir daqui.
  static const troca = 7750, maximoDeTrocas = 26;
  /// Um aviso por conta deixada para o dia dela.
  static int contaNoDia(String chave) => 7800 + chave.codeUnits.fold(0, (s, c) => (s * 31 + c) % 900);
  static final _plugin = FlutterLocalNotificationsPlugin();
  static Future<void> _fila = Future.value();
  static bool get _tem => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// [todoDia] repete na mesma hora; [forte] toca e vibra com a tela apagada;
  /// [discreto] só aparece com o celular desbloqueado.
  static Future<void> marcar(int id, Mascote m, DateTime hora, String titulo, String texto, {bool discreto = false, String abre = '', bool todoDia = false, bool forte = false}) {
    if (!_tem) return Future.value();
    return _fila = _fila.then((_) async {
      tzdata.initializeTimeZones();
      tz.setLocalLocation(tz.getLocation('America/Sao_Paulo'));
      final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      await android?.requestNotificationsPermission();
      final exato = forte && (await android?.canScheduleExactNotifications() ?? false);
      final canal = forte
          ? avisoDe(m, 'viver_tempo', 'Tempo terminando', texto: texto, importancia: Importance.max, uso: AudioAttributesUsage.alarm)
          : avisoDe(m, 'viver_lembrete', 'Lembretes que você pediu', texto: texto, discreto: discreto);
      await _plugin.zonedSchedule(id, m.titulo(titulo), texto, tz.TZDateTime.from(hora, tz.local), canal,
          androidScheduleMode: exato ? AndroidScheduleMode.exactAllowWhileIdle : AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
          matchDateTimeComponents: todoDia ? DateTimeComponents.time : null, payload: abre);
    }).catchError((Object e) => debugPrint('[Aviso $id] $e'));
  }

  static Future<void> desmarcar(int id) => !_tem ? Future.value() : _fila = _fila.then((_) => _plugin.cancel(id)).catchError((Object e) => debugPrint('[Aviso $id] $e'));
}
