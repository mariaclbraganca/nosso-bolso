import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/comida_provider.dart';
import '../../core/providers/compras_provider.dart';
import '../../core/providers/fixos_provider.dart';
import '../../core/providers/guia_provider.dart' show guiaProvider;
import '../../core/providers/plano_provider.dart';
import '../../core/providers/treino_provider.dart';
import '../../ui/theme/nb_theme.dart';
import '../shell/escolha_modulo_screen.dart' show resumoDoTreino;

/// A linha útil da placa de cada castelo, com o que o app já sabe. Nada novo é buscado.
Map<String, String> linhasDoReino(WidgetRef ref) {
  final l = ref.watch(limiteMesProvider).valueOrNull;
  final resolver = ref.watch(contasProximasProvider).length + (ref.watch(comprasPendentesProvider).valueOrNull?.length ?? 0);
  final comida = ref.watch(minhaComidaProvider), guia = ref.watch(guiaProvider), treino = resumoDoTreino(ref.watch(meuTreinoProvider));
  return {
    'familia': 'Reunião, recados e mural',
    'bolso': resolver > 0 ? '$resolver para resolver' : l != null ? 'Pode gastar ${brl(l.podeGastar)}' : 'Gastos e contas da casa',
    'alimentacao': comida == null || !comida.eu.feita ? 'Vamos começar?' : '${comida.gruposHoje.length} de 5 grupos no prato',
    'exercicios': treino == '—' ? 'Movimento do seu jeito' : 'Hoje: $treino',
    'mente': 'Só você vê',
    'lazer': 'Ideias e sonhos da casa',
    'guia': guia != null && guia.r.pronta ? (guia.agora?.titulo ?? 'O dia acabou') : 'Uma coisa por vez',
    'afazeres': 'O que é seu para hoje',
  };
}
