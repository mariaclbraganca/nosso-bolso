import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../plano/falas.dart' show nomeDoMes;
import '../services/aviso_pode_gastar.dart';
import 'plano_provider.dart';

/// Mantém o aviso das 11h30 com o "pode gastar" atual do mês corrente.
/// Observado pelo Shell: reagenda sempre que o valor muda.
final avisoPodeGastarProvider = Provider.autoDispose<void>((ref) {
  final hoje = DateTime.now();
  final mesHoje = '${hoje.year}-${hoje.month.toString().padLeft(2, '0')}';
  final l = ref.watch(limiteMesProvider).valueOrNull;
  if (l == null || l.mes != mesHoje) return;
  AvisoPodeGastar.agendar(valor: l.podeGastar, nomeMes: nomeDoMes(mesHoje));
});
