import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/cuidar/alimentos.dart' show junta;
import '../../../core/providers/treino_provider.dart';
import '../../../ui/theme/nb_theme.dart';
import '../jejum/hoje_jejum.dart' show BarraProgresso;
import '../pecas/linhas.dart';
import '../pecas/pecas.dart';
import 'encontro_familia.dart';

/// A meta somada da casa, sem ranking e sem dizer quanto cada um fez.
class CartaoFamilia extends ConsumerWidget {
  const CartaoFamilia({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final f = ref.watch(familiaCuidandoProvider).valueOrNull;
    if (f == null || f.meta == 0 || !f.participo) return const SizedBox.shrink();
    return CartaoCuidar(titulo: 'A família nesta semana', filhos: [
      Text('${f.somados} de ${f.meta} cuidados somados', style: NBText.corpo),
      const SizedBox(height: 8),
      BarraProgresso(f.somados / f.meta, NBColors.verde),
      const SizedBox(height: 8),
      if (f.hoje.isNotEmpty) Text('${f.hoje.length == 1 ? 'Cuidou' : 'Cuidaram'} de si hoje: ${_nomes(f.hoje)}.', style: NBText.corpo),
      Text('A meta é de todos juntos. Sem ranking.', style: apoio),
      BotaoLargo('Encontro de domingo', onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => EncontroFamilia(f)))),
    ]);
  }

  /// [junta] escreve em minúsculas do segundo em diante; nome não pode.
  static String _nomes(List<String> l) => l.length < 2 ? l.join() : '${l.take(l.length - 1).join(', ')} e ${l.last}';
}

/// O que falta na despensa, para a conversa do encontro.
String faltaNaDespensa(Iterable<String> nomes) => nomes.isEmpty ? 'A despensa está em dia.' : 'Faltam na despensa: ${junta([for (final n in nomes) n.toLowerCase()])}.';
