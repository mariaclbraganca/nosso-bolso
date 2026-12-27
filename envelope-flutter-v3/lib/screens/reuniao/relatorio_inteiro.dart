import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/metas_provider.dart';
import '../../core/providers/reuniao_provider.dart';
import '../cuidar/pecas/tela_simples.dart';
import 'passos.dart';
import 'reuniao_tela.dart';

/// Os onze assuntos em uma tela, com o resultado de cada um.
class RelatorioInteiro extends ConsumerWidget {
  const RelatorioInteiro({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(dinheiroDaSemanaProvider), d = s?.d, r = ref.watch(reuniaoProvider).valueOrNull ?? const Reuniao({}), hoje = ref.watch(relogioReuniaoProvider);
    final boas = oQueDeuCerto(d, r).length, novos = r.novos(hoje).length, metas = ref.watch(metasProvider).valueOrNull ?? const [];
    const espera = 'Ainda carregando';
    String dinheiro(String Function(RelatorioSemana d) f) => d == null ? espera : f(d);
    String resumo(Passo p) => switch (p) {
          Passo.certo => boas == 0 ? 'Para contar em voz alta' : '$boas ${boas == 1 ? 'coisa boa' : 'coisas boas'} nesta semana',
          Passo.mes => dinheiro((d) => '${reais(d.comeca)} já comprometidos. ${d.faltaDeFreela >= 1 ? 'Faltam ${reais(d.faltaDeFreela)} de freela' : 'O mês está coberto'}'),
          Passo.variam => dinheiro((d) => '${reais(d.gasto)} de ${reais(d.combinado)}'),
          Passo.semana => dinheiro((d) => '${reais(d.gastoDaSemana)}, ${d.acima.isEmpty ? 'nenhum' : d.acima.length} acima do costume'),
          Passo.ritmo => dinheiro((d) => d.cedoParaPrever ? 'Ainda é cedo para prever' : '${reais(d.fecha)}: ${reais(d.passa.abs())} ${d.passa > 0 ? 'acima' : 'abaixo'} do combinado'),
          Passo.sete => s == null ? espera : s.contas.isEmpty ? 'Nenhuma conta' : '${s.contas.length} ${s.contas.length == 1 ? 'conta' : 'contas'}, ${reais(s.totalContas)}',
          Passo.comida => !r.lida ? espera : '${r.comida[0]} naturais, ${r.comida[1]} simples, ${r.comida[2]} industrializadas',
          Passo.corpo => !r.lida ? espera : 'A casa se mexeu ${r.movimento.total} ${r.movimento.total == 1 ? 'vez' : 'vezes'}',
          Passo.metas => 'As metas da casa e de cada um',
          Passo.sonho => metas.isEmpty ? 'Um descanso para escolher' : '${metas.first['nome'] ?? 'O sonho da casa'}',
          Passo.combina => novos == 0 ? 'Ainda não escolhidos' : '$novos de até $maximoDeCombinados escolhidos',
        };
    return TelaSimples('O relatório inteiro', filhos: [
      Text('Toque em uma linha para abrir o assunto.', style: apoio),
      const SizedBox(height: 12),
      for (final b in {for (final p in Passo.values) p.bloco})
        CartaoCuidar(titulo: b, filhos: [
          for (final p in Passo.values)
            if (p.bloco == b)
              Linha(p.nome, texto: resumo(p), fim: const Icone('vai'), onTap: () {
                ref.read(conversaProvider.notifier).update((c) => (passo: p.index, evitar: c.evitar, lazer: c.lazer));
                Navigator.of(context).pushReplacement(MaterialPageRoute<void>(builder: (_) => const ReuniaoTela()));
              }),
        ]),
    ]);
  }
}
