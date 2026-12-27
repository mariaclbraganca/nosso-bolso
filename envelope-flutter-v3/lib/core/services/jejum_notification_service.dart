import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import '../cuidar/horarios.dart';
import '../cuidar/jejum_avisos.dart';
import '../cuidar/jejum_regras.dart';
import 'mascote_aviso.dart';

/// Avisos do jejum no Android: o tempo fixo enquanto a pessoa jejua e os
/// lembretes que ela ligou, marcados no próprio celular.
class JejumNotificationService {
  static const _idTempo = 7401, _base = 7500, _quantos = 20;
  static final _plugin = FlutterLocalNotificationsPlugin();
  static Timer? _minuto;
  static bool _pronto = false;
  static const _canais = {'jejum_janela': 'Começo e fim do jejum', 'jejum_hidratacao': 'Lembrete de água'};
  static String? _ultimo;
  static Future<void> _fila = Future.value();

  static Future<void> _preparar() async {
    if (_pronto) return;
    tzdata.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('America/Sao_Paulo'));
    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    await android?.requestNotificationsPermission();
    for (final (id, nome, forca) in const [
      ('jejum_timer', 'Tempo do jejum', Importance.low),
      ('jejum_janela', 'Começo e fim do jejum', Importance.high),
      ('jejum_hidratacao', 'Lembrete de água', Importance.defaultImportance),
    ]) {
      await android?.createNotificationChannel(AndroidNotificationChannel(id, nome, importance: forca));
    }
    _pronto = true;
  }

  /// Deixa o celular igual ao estado atual. Chamar de novo não repete nada.
  static Future<void> sincronizar({required DateTime? inicio, required double? meta, required List<AvisoJejum> avisos}) {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return Future.value();
    final marca = '$inicio $meta $avisos';
    if (marca == _ultimo) return Future.value();
    _ultimo = marca;
    return _fila = _fila.then((_) => _aplicar(inicio, meta, avisos)).catchError((Object e) {
      _ultimo = null;
      debugPrint('[Jejum] avisos: $e'); // aviso nunca derruba o jejum
    });
  }

  static Future<void> _aplicar(DateTime? inicio, double? meta, List<AvisoJejum> avisos) async {
    if (inicio == null && avisos.isEmpty && !_pronto) return; // não pede permissão à toa
    await _preparar();
    _minuto?.cancel();
    if (inicio == null) {
      await _plugin.cancel(_idTempo);
    } else {
      await _mostrar(inicio, meta);
      _minuto = Timer.periodic(const Duration(minutes: 1), (_) => _mostrar(inicio, meta).ignore());
    }
    await Future.wait([for (var i = 0; i < _quantos; i++) _plugin.cancel(_base + i)]);
    for (final (i, a) in avisos.take(_quantos).indexed) {
      await _plugin.zonedSchedule(
        _base + i, Mascote.raposa.titulo(a.titulo), a.texto, tz.TZDateTime.from(a.hora, tz.local),
        avisoDe(Mascote.raposa, a.canal, _canais[a.canal] ?? 'Jejum', texto: a.texto, discreto: a.canal == 'jejum_janela'),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
      );
    }
  }

  static Future<void> _mostrar(DateTime inicio, double? meta) {
    final m = MomentoJejum.em(agora: DateTime.now(), plano: planoInicial, inicioAtivo: inicio, metaAtiva: meta);
    return _plugin.show(
      _idTempo,
      'Em jejum há ${horasMinutos(m.passou)}',
      m.chegou ? 'Você chegou onde queria. Coma quando quiser.' : 'Até ${horaTexto(m.fim)} · ${m.etapa.nome}',
      NotificationDetails(
        android: AndroidNotificationDetails(
          'jejum_timer', 'Tempo do jejum',
          largeIcon: DrawableResourceAndroidBitmap(Mascote.raposa.figura), visibility: NotificationVisibility.secret,
          importance: Importance.low, priority: Priority.low,
          ongoing: true, autoCancel: false, onlyAlertOnce: true, showWhen: false,
          showProgress: true, maxProgress: 100, progress: (m.parte * 100).clamp(0, 100).toInt(),
        ),
      ),
    );
  }
}
