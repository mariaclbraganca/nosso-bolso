import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/seu_dia_provider.dart';
import '../../ui/theme/nb_theme.dart';
import '../cuidar/pecas/tela_simples.dart';

/// O motivo da tarefa que está na tela, sem segredo.
class PorqueAgora extends StatelessWidget {
  const PorqueAgora(this.t, {super.key});
  final Tarefa t;

  @override
  Widget build(BuildContext context) => TelaSimples('Por que isto agora?', filhos: [
        CartaoCuidar(titulo: t.titulo, filhos: [Text(t.porque, style: NBText.corpo)]),
        const CartaoCuidar(titulo: 'Como eu escolho', filhos: [
          Pontos(numerados: true, ['O que vence hoje nunca some.', 'A comida aparece perto do seu horário de comer.', 'O treino respeita o descanso e o jejum.', 'No dia difícil, eu tiro tudo o que pode esperar.']),
        ]),
        BotaoLargo('Voltar para o que fazer agora', tipo: TipoBotao.principal, onTap: () => Navigator.pop(context)),
      ]);
}

class DiaTodo extends ConsumerWidget {
  const DiaTodo({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final e = ref.watch(seuDiaProvider), meu = e?.meu;
    bool feito(Tarefa t) => t.feita || meu!.feitos.contains(t.chave);
    bool adiado(Tarefa t) => meu!.adiados.contains(t.chave);
    return TelaSimples('O dia todo', filhos: [
      if (e == null || e.tarefas.isEmpty)
        CartaoCuidar(filhos: [Text('Hoje não tem nada marcado para você.', style: NBText.corpo)])
      else
        CartaoCuidar(filhos: [
          for (final (i, t) in e.tarefas.indexed)
            Linha(t.titulo,
                traco: i > 0,
                texto: feito(t) ? 'Feito' : adiado(t) ? 'Ficou para amanhã' : 'Ainda hoje',
                fim: feito(t)
                    ? const Icone('ok', cor: NBColors.verde)
                    : adiado(t)
                        ? TextButton(onPressed: () => ref.desmarcarTarefa('adiados', t.chave), child: const Text('Fazer hoje'))
                        : null),
        ]),
      BotaoLargo('Voltar para o que fazer agora', tipo: TipoBotao.principal, onTap: () => Navigator.pop(context)),
    ]);
  }
}
