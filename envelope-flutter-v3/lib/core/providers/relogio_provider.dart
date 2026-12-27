import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A hora de agora, que a primeira tela acerta de minuto em minuto e quando o
/// app volta a abrir. Quem depende da hora não fica preso ao dia de ontem.
final relogioProvider = StateProvider<DateTime>((_) => DateTime.now());
