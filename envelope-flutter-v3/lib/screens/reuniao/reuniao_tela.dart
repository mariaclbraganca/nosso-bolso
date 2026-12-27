import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/reuniao_provider.dart';
import '../cuidar/pecas/tela_simples.dart';
import 'passos.dart';
import 'passos_combinados.dart';
import 'passos_futuro.dart';
import 'passos_mes.dart';
import 'passos_semana.dart';
import 'passos_vida.dart';
import 'relatorio_inteiro.dart';

Widget _conteudo(Passo p) => switch (p) {
      Passo.certo => const PassoCerto(),
      Passo.mes => const PassoMes(),
      Passo.variam => const PassoVariam(),
      Passo.semana => const PassoSemana(),
      Passo.ritmo => const PassoRitmo(),
      Passo.sete => const PassoSete(),
      Passo.comida => const PassoComida(),
      Passo.corpo => const PassoCorpo(),
      Passo.metas => const PassoMetas(),
      Passo.sonho => const PassoSonho(),
      Passo.combina => const PassoCombina(),
    };

/// A reunião, um assunto por vez. Voltar anda um passo; sair não perde nada.
class ReuniaoTela extends ConsumerWidget {
  const ReuniaoTela({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final n = ref.watch(conversaProvider).passo, total = Passo.values.length;
    void ir(int p) => ref.read(conversaProvider.notifier).update((c) => (passo: p, evitar: c.evitar, lazer: c.lazer));
    if (n >= total) {
      return TelaSimples('Reunião terminada', onVoltar: () => ir(total - 1), filhos: [
        const FimDaReuniao(),
        BotaoLargo('Voltar ao começo', tipo: TipoBotao.principal, onTap: () {
          ir(0);
          Navigator.pop(context);
        }),
        BotaoLargo('Ver o relatório inteiro', onTap: () => abrirTela(context, const RelatorioInteiro())),
      ]);
    }
    final p = Passo.values[n], ultimo = n == total - 1;
    return TelaSimples(p.nome, passo: (n + 1, total), onVoltar: n == 0 ? null : () => ir(n - 1), filhos: [
      Text('${p.bloco}. Passo ${n + 1} de $total', style: apoio),
      _conteudo(p),
      BotaoLargo(ultimo ? 'Terminar a reunião' : 'Continuar: ${_minusculo(Passo.values[n + 1].nome)}', tipo: TipoBotao.principal, onTap: () {
        if (ultimo) _guardarRetrato(ref);
        ir(n + 1);
      }),
      LinkCuidar('Ver tudo junto', onTap: () => abrirTela(context, const RelatorioInteiro())),
    ]);
  }

  static String _minusculo(String t) => '${t[0].toLowerCase()}${t.substring(1)}';

  /// Serve só para comparar nos próximos domingos: sem ele, a reunião segue.
  void _guardarRetrato(WidgetRef ref) {
    final d = ref.read(dinheiroDaSemanaProvider)?.d;
    if (d != null) ref.read(reuniaoProvider.notifier).guardarSemana(ref.read(relogioReuniaoProvider), d).ignore();
  }
}
