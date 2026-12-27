import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/comida_provider.dart';
import '../../../ui/theme/nb_theme.dart';
import '../../../ui/unicorn/unicorn.dart';
import '../pecas/linhas.dart';
import '../pecas/pecas.dart';
import '../pecas/raposa_tela.dart';
import 'navegacao.dart';

/// O que o app entendeu e o que faz com isso.
class RetratoComida extends ConsumerWidget {
  const RetratoComida(this.m, {super.key});
  final MinhaComida m;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = m.eu.entendi;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const TopoComida('Seu retrato', para: TelaComida.meu),
      raposaNa('retrato', texto: ref.watch(perguntaProvider).fim ? 'Prontinho! Olha o que eu entendi de você. Está errado? Toque em “Mudar”.' : null, humor: UnicornMood.celebrate),
      CartaoCuidar(titulo: 'O que eu faço com o que você contou', filhos: [
        if (l.isEmpty) Text('Você pulou quase tudo, e tudo bem. Posso perguntar de novo quando quiser.', style: NBText.corpo),
        for (final (k, (t, x)) in l.indexed) Linha(t, texto: x, traco: k > 0),
      ]),
      ToqueAqui.cartao('retrato', child: CartaoCuidar(titulo: 'Suas respostas', filhos: [
        for (final (k, (t, x)) in m.eu.resumo.indexed)
          Linha(t,
              texto: x.isEmpty ? 'Nada marcado' : x,
              traco: k > 0,
              fim: TextButton(
                  onPressed: () {
                    ref.read(perguntaProvider.notifier).state = (n: k, so: true, fim: false);
                    ref.irComida(TelaComida.perguntas);
                  },
                  child: Text('Mudar', semanticsLabel: 'Mudar $t'))),
      ])),
      Atalho('exame', 'Tem exame de sangue?', 'Deixa a sugestão ainda mais sua', onTap: () => ref.irComida(TelaComida.exames)),
      BotaoLargo('Ir para o meu dia', tipo: TipoBotao.principal, onTap: () => ref.irComida(TelaComida.hoje)),
    ]);
  }
}
