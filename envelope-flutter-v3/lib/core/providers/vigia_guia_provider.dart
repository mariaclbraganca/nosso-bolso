import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../guia/avisos_guia.dart';
import '../services/avisos_guia_service.dart';
import '../services/avisos_viver_service.dart';
import 'cuidar_provider.dart';
import 'extra_provider.dart';
import 'guia_provider.dart';
import 'mente_provider.dart';
import 'treino_provider.dart';

/// O guia está mandando os avisos? Então os outros lembretes do mesmo assunto
/// se calam, para nada chegar em dobro.
final guiaAvisaProvider = Provider<bool>((ref) => Rotina(ref.watch(estadoCuidarProvider).secao('rotina')).avisa);

/// Mantém os avisos de hoje, amanhã e depois iguais ao guia.
final vigiaGuiaProvider = Provider<void>((ref) {
  final e = ref.watch(guiaProvider);
  if (e == null) return;
  if (!e.r.avisa) {
    AvisosGuia.sincronizar(const [], ligado: false);
    return;
  }
  final treino = ref.read(meuTreinoProvider), pausa = ref.read(extraProvider).valueOrNull?.titulo ?? '';
  // Nos próximos dias ainda não se sabe como a pessoa vai estar.
  final comum = DadosGuia(exercicio: 'Hora do exercício', minutosExercicio: dadosDoTreino(treino, const DiaGuia()).minutosExercicio, podeBicicleta: e.x.podeBicicleta, pausa: pausa,
      comidas: {for (final k in e.x.comidas.keys) k: k == 'alm' ? e.x.comidas[k]! : 'Abra o guia e veja o que comer'});
  AvisosGuia.sincronizar([
    (dia: e.dia, avisos: avisosDoDia(e.r, e.dia, e.passos, d: e.d)),
    for (var i = 1; i <= 2; i++)
      if (DateTime(e.dia.year, e.dia.month, e.dia.day + i) case final d) (dia: d, avisos: avisosDoDia(e.r, d, passosDoDia(e.r, d, x: comum))),
  ], ligado: true);
  AvisosViver.desmarcar(AvisosViver.dormir);
});

extension LigarAvisosGuia on WidgetRef {
  Future<void> ligarAvisosDoGuia(bool sim) async {
    await guardarRotina({'avisos': sim});
    final m = read(menteProvider);
    if (!sim) marcarSono(m.horaDeDormir, m.avisaDormir); // volta o que o guia tinha calado
  }
}
