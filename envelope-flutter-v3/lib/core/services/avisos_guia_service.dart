import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import '../guia/avisos_guia.dart';
import 'avisos_refeicao.dart';
import 'mascote_aviso.dart';

/// Os avisos do guia, marcados para hoje e mais dois dias. Cada mascote manda o
/// seu. Sem abrir o app por três dias, eles param sozinhos.
class AvisosGuia {
  static const chave = 'guia_avisos', abre = 'guia';
  static const _base = 51000, _quantos = 90;
  static final _plugin = FlutterLocalNotificationsPlugin();
  static Future<void> _fila = Future.value();
  static String? _ultimo;
  static bool get _tem => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static Future<void> sincronizar(List<({DateTime dia, List<AvisoGuia> avisos})> dias, {required bool ligado}) {
    final marca = '$ligado $dias';
    if (!_tem || marca == _ultimo) return Future.value();
    _ultimo = marca;
    return _fila = _fila.then((_) => _aplicar(dias, ligado)).catchError((Object e) {
      _ultimo = null;
      debugPrint('[Guia] avisos: $e');
    });
  }

  static Future<void> _aplicar(List<({DateTime dia, List<AvisoGuia> avisos})> dias, bool ligado) async {
    final p = await SharedPreferences.getInstance(), antes = p.getBool(chave) ?? false;
    if (!ligado && !antes) return; // nunca montou: não há o que mexer
    tzdata.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('America/Sao_Paulo'));
    if (ligado != antes) {
      await p.setBool(chave, ligado);
      await AvisosRefeicao.agendar(); // quem lembra de comer passa a ser só um
    }
    for (var i = 0; i < _quantos; i++) {
      await _plugin.cancel(_base + i);
    }
    final agora = DateTime.now();
    final l = [
      for (final x in dias)
        for (final a in x.avisos)
          if (DateTime(x.dia.year, x.dia.month, x.dia.day, 0, a.minuto) case final h when h.isAfter(agora)) (h, a),
    ];
    for (final (i, (h, a)) in l.take(_quantos).indexed) {
      final m = Mascote.values.byName(a.quem);
      await _plugin.zonedSchedule(_base + i, a.discreto && a.quem == 'ultrax' ? '${m.nome}: ${a.titulo}' : m.titulo(a.titulo), a.texto, emBrasilia(h),
          avisoDe(m, 'guia_do_dia', 'Meu guia do dia', texto: a.texto, discreto: a.discreto),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle, uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime, payload: abre);
    }
  }
}
