import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/saude_api_service.dart';

/// Pesagens da própria pessoa, da mais nova para a mais antiga.
final historicoPesoProvider =
    FutureProvider.autoDispose.family<Map<String, dynamic>, String>((ref, membroId) => SaudeApiService.getHistoricoPeso(membroId));
