import 'dart:typed_data';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

/// Quem assina cada aviso do celular. É sempre o mesmo de dentro do app:
/// Raposa na comida, Ultrax nos exercícios, Rabbit no descanso, Geronimo nas
/// contas, Astrix nas compras, Happy no que foi combinado e Sweet no bom dia.
enum Mascote {
  raposa('Raposa'),
  ultrax('Ultrax'),
  rabbit('Rabbit'),
  geronimo('Geronimo'),
  astrix('Astrix'),
  happy('Happy'),
  sweet('Sweet');

  const Mascote(this.nome);
  final String nome;

  /// O desenho em `res/drawable-nodpi/mascote_<nome>.png`.
  String get figura => 'mascote_$name';

  /// "Raposa: hora de comer".
  String titulo(String t) => t.startsWith(RegExp('[A-Z][A-Z]')) ? '$nome: $t' : '$nome: ${t[0].toLowerCase()}${t.substring(1)}';
}

/// Um aviso com o rosto do mascote. O que tem valor em dinheiro, ou [discreto],
/// só aparece com o celular desbloqueado.
NotificationDetails avisoDe(
  Mascote m,
  String canal,
  String nomeDoCanal, {
  String texto = '',
  bool discreto = false,
  Importance importancia = Importance.high,
  AudioAttributesUsage uso = AudioAttributesUsage.notification,
  bool som = true,
}) =>
    NotificationDetails(
      android: AndroidNotificationDetails(
        canal,
        nomeDoCanal,
        importance: importancia,
        priority: importancia.value >= Importance.high.value ? Priority.high : Priority.defaultPriority,
        playSound: som,
        audioAttributesUsage: uso,
        largeIcon: DrawableResourceAndroidBitmap(m.figura),
        styleInformation: texto.length > 40 ? BigTextStyleInformation(texto) : null,
        visibility: discreto || texto.contains(r'R$') ? NotificationVisibility.secret : NotificationVisibility.public,
      ),
    );

/// Vibração do alarme.
final vibracaoDeAlarme = Int64List.fromList([0, 1000, 500, 1000, 500, 1000]);

/// Marca para um dia e uma hora de Brasília.
tz.TZDateTime emBrasilia(DateTime d) => tz.TZDateTime(tz.local, d.year, d.month, d.day, d.hour, d.minute);
