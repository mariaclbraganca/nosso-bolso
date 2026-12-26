import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/cuidar/exercicio/escolha_treino.dart';
import '../../../core/cuidar/exercicio/semana_treino.dart' show segundaDe;
import '../../../core/cuidar/horarios.dart';
import '../../../core/providers/treino_provider.dart';
import '../../../core/services/app_navigator.dart';
import '../exercicios/acoes_treino.dart';
import '../pecas/pecas.dart';

/// Abre a respiração de três minutos direto, sem passar por pergunta nenhuma.
void respirarAgora(WidgetRef ref, MeuTreino m) {
  ref.comecarTreino(m, const Sugestao('respirar', 'costas', 3, []));
  abrirDestino(Destino.exercicios);
}

/// Semana cheia de contas: a Sweet oferece respirar, dentro de Finanças.
/// Nenhum valor entra aqui e nada disso vai para os outros módulos.
class ConviteRespirar extends ConsumerWidget {
  const ConviteRespirar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final m = ref.watch(meuTreinoProvider);
    if (m == null || !m.dia.semanaCheia || !m.perfil.conversou || m.deHoje.isNotEmpty) return const SizedBox.shrink();
    final semana = chaveDia(segundaDe(m.agora));
    if (m.perfil.dados['sem_convite'] == semana) return const SizedBox.shrink();
    return CartaoCuidar(filhos: [
      const FalaCuidar.sweet('Antes de olhar uma por uma, quer respirar comigo? Leva três minutos.'),
      BotaoLargo('Respirar 3 minutos', tipo: TipoBotao.principal, onTap: () => respirarAgora(ref, m)),
      BotaoLargo('Agora não', onTap: () => ref.mudarTreino({'sem_convite': semana})),
    ]);
  }
}
