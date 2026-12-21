import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;
import '../../ui/theme/nb_theme.dart' show brl;

/// Aviso diário às 11h30: "Pode gastar ainda em dezembro: R$ X".
///
/// O Android mostra um texto fixo na hora marcada, então o app reagenda o
/// aviso com o valor novo sempre que o "pode gastar" muda (o valor é o da
/// última vez que o app abriu). Vale só para o mês corrente.
class AvisoPodeGastar {
  static const chave = 'notif_pode_gastar';
  static const _id = 8;
  static const _hora = 11, _minuto = 30;
  static String? _ultimo;

  static Future<void> agendar({required double valor, required String nomeMes}) async {
    if (kIsWeb) return;
    final texto = valor < 0
        ? 'Você passou ${brl(-valor)} do orçado de $nomeMes.'
        : 'Pode gastar ainda em $nomeMes: ${brl(valor)}.';
    if (texto == _ultimo) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final plugin = FlutterLocalNotificationsPlugin();
      if (!(prefs.getBool(chave) ?? true)) {
        await plugin.cancel(_id);
        return;
      }
      final agora = tz.TZDateTime.now(tz.local);
      var quando = tz.TZDateTime(tz.local, agora.year, agora.month, agora.day, _hora, _minuto);
      if (quando.isBefore(agora)) quando = quando.add(const Duration(days: 1));
      await plugin.zonedSchedule(
        _id,
        'Seu mês hoje',
        texto,
        quando,
        const NotificationDetails(
          android: AndroidNotificationDetails('pode_gastar', 'Pode gastar no mês',
              importance: Importance.high, priority: Priority.high),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time,
        payload: 'financeiro',
      );
      _ultimo = texto;
    } catch (e) {
      debugPrint('[AvisoPodeGastar] $e');
    }
  }

  static Future<void> cancelar() async {
    _ultimo = null;
    if (!kIsWeb) await FlutterLocalNotificationsPlugin().cancel(_id);
  }
}
