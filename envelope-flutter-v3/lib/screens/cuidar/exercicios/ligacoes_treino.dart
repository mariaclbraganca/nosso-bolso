import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/comida_provider.dart' show ligado;
import '../../../core/providers/cuidar_provider.dart';
import '../pecas/linhas.dart';

/// O que um módulo pode contar para o outro. Desligar vale na hora.
class LigacoesModulos extends ConsumerWidget {
  const LigacoesModulos({super.key});
  static const _itens = [
    ('jejum', 'Se estou em jejum', 'Para o treino ficar leve na hora certa'),
    ('contas', 'Se a semana está cheia de contas', 'Só isso, nunca valores'),
    ('comida', 'Refeições e treinos', 'Para esperar depois de comer e sugerir o que comer depois da força'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final e = ref.watch(estadoCuidarProvider);
    return Column(children: [
      for (final (k, nome, texto) in _itens)
        Chave(nome, texto, ligada: ligado(e, k), onMudou: (v) => ref.read(cuidarProvider.notifier).guardarSecao('ligacoes', {k: v})),
    ]);
  }
}
