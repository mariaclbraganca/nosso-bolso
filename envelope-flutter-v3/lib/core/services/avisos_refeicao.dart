import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'mascote_aviso.dart';

/// Os quatro lembretes de comer, da Raposa. Cada refeição tem a própria chave:
/// desligar uma não mexe nas outras. Com o guia do dia ligado, quem lembra é ele.
class AvisosRefeicao {
  static const _guia = 'guia_avisos';
  static final _plugin = FlutterLocalNotificationsPlugin();
  static const _horas = [
    (1, 'notif_cafe', 7, 30, 'Hora do café da manhã', 'Veja uma ideia para hoje.'),
    (2, 'notif_almoco', 12, 0, 'Hora do almoço', 'Coma com calma. Depois, marque aqui.'),
    (3, 'notif_lanche', 15, 30, 'Hora do lanche', 'Uma fruta já resolve.'),
    (4, 'notif_jantar', 19, 0, 'Hora do jantar', 'Veja o que dá para fazer com o que tem em casa.'),
  ];

  static Future<void> agendar() async {
    final p = await SharedPreferences.getInstance(), guia = p.getBool(_guia) ?? false, agora = DateTime.now();
    for (final (id, chave, h, m, titulo, texto) in _horas) {
      await _plugin.cancel(id);
      if (guia || !(p.getBool('notif_refeicoes') ?? true) || !(p.getBool(chave) ?? true)) continue;
      final hoje = DateTime(agora.year, agora.month, agora.day, h, m);
      await _plugin.zonedSchedule(id, Mascote.raposa.titulo(titulo), texto, emBrasilia(hoje.isBefore(agora) ? DateTime(hoje.year, hoje.month, hoje.day + 1, h, m) : hoje),
          avisoDe(Mascote.raposa, 'refeicoes', 'Lembretes de refeição', texto: texto),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
          matchDateTimeComponents: DateTimeComponents.time, payload: 'nutricao');
    }
  }
}
