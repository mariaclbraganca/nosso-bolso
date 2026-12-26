import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Aba aberta em cada módulo (global para notificações e atalhos abrirem direto).
final abaAlimentacaoProvider = StateProvider<int>((ref) => 0); // 0 Alimentação, 2 Jejum
const abaJejum = 2;
