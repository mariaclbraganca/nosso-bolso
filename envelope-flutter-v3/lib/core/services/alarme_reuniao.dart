import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import '../reuniao/quando_reuniao.dart';
import 'mascote_aviso.dart';

enum SomReuniao {
  forte('Forte', 'Toca mesmo no silencioso'),
  suave('Suave', 'Um toque só, para quem se assusta com barulho'),
  mudo('Sem som', 'Só vibra e mostra o aviso');

  const SomReuniao(this.nome, this.texto);
  final String nome, texto;
}

/// O alarme da reunião de domingo e os lembretes dos combinados. Ficam marcados
/// no celular: tocam mesmo com o app fechado e sem internet.
class AlarmeReuniao {
  static const abre = 'reuniao', chave = 'notif_reuniao';
  static const _base = 50100, _semanas = 8, _depois = 50109, _teste = 50110, _lembretes = 7740, _quantos = 12;
  static const _som = 'reuniao_som', _hora = 'reuniao_hora', _mudou = 'reuniao_mudou';
  static final _plugin = FlutterLocalNotificationsPlugin();
  static Future<void> _fila = Future.value();
  static String? _ultimo, _ultimoLembrete;
  static bool get _tem => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static Future<void> _faz(String oque, Future<void> Function() f) => !_tem
      ? Future.value()
      : _fila = _fila.then((_) {
          tzdata.initializeTimeZones();
          tz.setLocalLocation(tz.getLocation('America/Sao_Paulo'));
          return f();
        }).catchError((Object e) => debugPrint('[Reunião] $oque: $e'));

  static Future<SomReuniao> som() async => SomReuniao.values.asNameMap()[(await SharedPreferences.getInstance()).getString(_som)] ?? SomReuniao.forte;
  static Future<void> trocarSom(SomReuniao s) async {
    await (await SharedPreferences.getInstance()).setString(_som, s.name);
    _ultimo = null;
    await agendar();
  }

  /// O que a família combinou. Repetir com os mesmos dados não faz nada.
  static Future<void> combinar(int hora, Map<String, dynamic>? mudou) async {
    final marca = '$hora $mudou';
    if (marca == _ultimo) return;
    _ultimo = marca;
    final p = await SharedPreferences.getInstance();
    await p.setInt(_hora, hora);
    await p.setString(_mudou, jsonEncode(mudou ?? const {}));
    await agendar();
  }

  static Future<void> agendar() => _faz('agendar', () async {
        final p = await SharedPreferences.getInstance(), s = await som();
        for (var i = 0; i < _semanas; i++) {
          await _plugin.cancel(_base + i);
        }
        if (!(p.getBool(chave) ?? true)) return;
        final mudou = jsonDecode(p.getString(_mudou) ?? '{}') as Map<String, dynamic>;
        final l = proximasReunioes(DateTime.now(), p.getInt(_hora) ?? 18, mudou.isEmpty ? null : mudou, quantas: _semanas);
        for (final (i, d) in l.take(_semanas).indexed) {
          await _marcar(_base + i, d, s);
        }
      });

  static Future<void> _marcar(int id, DateTime d, SomReuniao s) async {
    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    final exato = await android?.canScheduleExactNotifications() ?? false;
    await _plugin.zonedSchedule(id, Mascote.happy.titulo('Hora da reunião da família'), 'O relatório já está pronto.', emBrasilia(d), NotificationDetails(android: _canal(s)),
        androidScheduleMode: exato ? AndroidScheduleMode.alarmClock : AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
        payload: abre);
  }

  /// O som de um canal não muda depois de criado: cada som tem o seu.
  static AndroidNotificationDetails _canal(SomReuniao s) => AndroidNotificationDetails(
        'reuniao_${s.name}_v1',
        'Reunião de domingo (${s.nome.toLowerCase()})',
        channelDescription: 'Alarme da reunião da família',
        importance: Importance.max,
        priority: Priority.max,
        category: AndroidNotificationCategory.alarm,
        largeIcon: DrawableResourceAndroidBitmap(Mascote.happy.figura),
        fullScreenIntent: true,
        audioAttributesUsage: s == SomReuniao.forte ? AudioAttributesUsage.alarm : AudioAttributesUsage.notification,
        sound: s == SomReuniao.forte ? const UriAndroidNotificationSound('content://settings/system/alarm_alert') : null,
        playSound: s != SomReuniao.mudo,
        enableVibration: true,
        vibrationPattern: vibracaoDeAlarme,
        additionalFlags: s == SomReuniao.forte ? Int32List.fromList([4]) : null, // repete até alguém tocar
        timeoutAfter: 120000, // no máximo dois minutos
        visibility: NotificationVisibility.public,
        actions: const [AndroidNotificationAction('abrir', 'Abrir', showsUserInterface: true)],
      );

  /// Só neste celular.
  static Future<void> emDezMinutos() => _faz('adiar', () async => _marcar(_depois, DateTime.now().add(const Duration(minutes: 10)), await som()));

  /// Toca agora, para a pessoa conhecer o som.
  static Future<void> experimentar() => _faz('experimentar', () async =>
      _plugin.show(_teste, Mascote.happy.titulo('É assim que eu chamo vocês'), 'Toque aqui para parar.', NotificationDetails(android: _canal(await som())), payload: ''));

  /// Para o que está tocando. O próximo domingo continua marcado.
  static Future<void> silenciar() => _faz('silenciar', () async {
        for (final n in await _plugin.getActiveNotifications()) {
          final id = n.id ?? 0;
          if (id >= _base && id <= _teste) await _plugin.cancel(id);
        }
      });

  /// Cada combinado avisa uma vez, no dia dele: às 9h, ou às 20h se for hoje.
  static Future<void> lembrar(List<({DateTime dia, String texto})> combinados) {
    final agora = DateTime.now(), avisos = horasDosCombinados(combinados, agora), marca = '$avisos';
    if (marca == _ultimoLembrete) return Future.value();
    _ultimoLembrete = marca;
    return _faz('lembrar', () async {
      for (var i = 0; i < _quantos; i++) {
        await _plugin.cancel(_lembretes + i);
      }
      for (final (i, a) in avisos.take(_quantos).indexed) {
        await _plugin.zonedSchedule(_lembretes + i, Mascote.happy.titulo('Combinado de hoje'), a.texto, emBrasilia(a.hora), avisoDe(Mascote.happy, 'combinados', 'Combinados da família', texto: a.texto),
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle, uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime, payload: abre);
      }
    });
  }
}
