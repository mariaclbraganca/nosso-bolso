import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A hora de agora, que a primeira tela acerta de minuto em minuto e quando o
/// app volta a abrir. Quem depende da hora não fica preso ao dia de ontem.
final relogioProvider = StateProvider<DateTime>((_) => DateTime.now());

/// Muda uma vez por hora: serve para refazer a tela sem refazer a cada minuto.
final horaCheiaProvider = Provider<DateTime>((ref) {
  final a = ref.watch(relogioProvider);
  return DateTime(a.year, a.month, a.day, a.hour);
});

/// A hora de agora, refeita quando muda a hora ou o dia. Sem isto, o app que
/// passa a noite aberto mostra o dia de ontem como se fosse hoje.
DateTime agoraVivo(Ref ref) {
  ref.watch(horaCheiaProvider);
  final relogio = ref.read(relogioProvider), agora = DateTime.now();
  return relogio.isAfter(agora) ? relogio : agora;
}
