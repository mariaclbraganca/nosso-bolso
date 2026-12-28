import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/cuidar/exercicio/escolha_treino.dart';
import '../../../core/cuidar/exercicio/montar_treino.dart';
import '../../../core/providers/treino_provider.dart';
import '../pecas/tela_simples.dart' show BotaoGrande;
import 'navegacao.dart';

/// O treino que a aba Hoje propõe, já com a troca que a pessoa fez.
({Sugestao s, List<Passo> passos}) treinoDeHoje(WidgetRef ref, MeuTreino m) {
  final minha = ref.watch(sugestaoProvider);
  final s = minha?.aula == null && minha != null ? minha : m.escolha.sugerir(m.chegou.isEmpty ? 'bem' : m.chegou);
  return (s: s, passos: montarTreino(m.escolha, s));
}

/// Ainda falta o treino de hoje? Quem já fez ou disse "Hoje não" não é chamado.
bool faltaTreinar(MeuTreino m) => m.deHoje.isEmpty && !m.hojeNao;

/// Em Trilhas e nas aulas, onde a pessoa pode se perder: leva ao treino do dia.
class IrAoTreinoDeHoje extends ConsumerWidget {
  const IrAoTreinoDeHoje(this.m, {super.key, this.fecha = false});
  final MeuTreino m;

  /// Está numa tela por cima, que precisa fechar.
  final bool fecha;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!faltaTreinar(m)) return const SizedBox.shrink();
    final t = treinoDeHoje(ref, m);
    return BotaoGrande('Fazer o treino de hoje', m.chegou.isEmpty ? 'Eu escolho por você' : '${t.s.titulo}, uns ${minutosDe(t.passos)} min', icone: 'dia', principal: true, onTap: () {
      ref.irHoje();
      if (fecha) Navigator.of(context).pop();
    });
  }
}
