import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;
import 'mascote_aviso.dart';

/// Os próximos 7 dias às 20h, menos hoje quando já passou da hora ou quando
/// [registrou] (yyyy-mm-dd) é hoje.
List<DateTime> diasDoLembrete(DateTime agora, String? registrou) {
  final hoje = DateTime(agora.year, agora.month, agora.day, 20);
  final pula = !agora.isBefore(hoje) || registrou == _dia(agora);
  return [for (var i = pula ? 1 : 0; i < 7; i++) DateTime(hoje.year, hoje.month, hoje.day + i, 20)];
}

String _dia(DateTime d) => d.toIso8601String().substring(0, 10);

/// Lembrete das 20h para quem ainda não registrou o que comeu no dia. Um aviso
/// por dia: o que se repete sozinho não deixa pular só o de hoje.
class LembreteRegistro {
  static const _chave = 'notif_streak', _feito = 'refeicao_registrada_em', _base = 60, _antigo = 5;
  static final _plugin = FlutterLocalNotificationsPlugin();

  static Future<void> agendar() async {
    await cancelar();
    final prefs = await SharedPreferences.getInstance();
    if (!(prefs.getBool(_chave) ?? true)) return;
    for (final d in diasDoLembrete(DateTime.now(), prefs.getString(_feito))) {
      await _plugin.zonedSchedule(
        _base + d.weekday,
        Mascote.raposa.titulo('Quer marcar o que comeu hoje?'),
        'Leva um toque. Se hoje não deu, tudo bem.',
        tz.TZDateTime(tz.local, d.year, d.month, d.day, d.hour),
        avisoDe(Mascote.raposa, 'streak', 'Registro do dia', importancia: Importance.defaultImportance),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
        payload: 'nutricao',
      );
    }
  }

  /// Tira também o aviso antigo, que se repetia todo dia.
  static Future<void> cancelar() async {
    for (final id in [_antigo, for (var i = 1; i <= 7; i++) _base + i]) {
      await _plugin.cancel(id);
    }
  }

  /// A pessoa registrou uma refeição de hoje: hoje não avisa mais.
  static Future<void> registrou() async {
    await (await SharedPreferences.getInstance()).setString(_feito, _dia(DateTime.now()));
    await agendar();
  }
}
