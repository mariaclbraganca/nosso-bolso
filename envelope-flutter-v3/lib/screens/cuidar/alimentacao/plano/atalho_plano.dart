import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/providers/plano_alimentar_provider.dart';
import '../../pecas/linhas.dart';
import '../navegacao.dart';

/// A porta de entrada do plano: o texto diz em que ponto a pessoa está.
class AtalhoPlano extends ConsumerWidget {
  const AtalhoPlano({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final m = ref.watch(meuPlanoProvider);
    if (m == null) return const SizedBox.shrink();
    return Atalho(
        'prato',
        'Meu plano alimentar',
        m.pronto
            ? 'O que comer em cada refeição e o que pode trocar'
            : m.comecou
                ? 'Continuar a entrevista: ${m.p.respondidas} de ${m.p.visiveis.length} respondidas'
                : 'Uma conversa de 10 minutos e eu monto o seu',
        onTap: () => ref.irComida(m.pronto ? TelaComida.plano : TelaComida.planoInicio));
  }
}
