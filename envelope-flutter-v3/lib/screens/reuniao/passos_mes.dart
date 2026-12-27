import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/plano/plano_mensal.dart' show valorDaReceita;
import '../../core/providers/reuniao_provider.dart';
import '../../ui/theme/nb_theme.dart';
import '../../ui/unicorn/unicorn.dart';
import '../cuidar/jejum/hoje_jejum.dart' show BarraProgresso;
import '../cuidar/pecas/tela_simples.dart';
import 'passos.dart';

/// Quanto o mês já começa gasto, o que entra com certeza e o que falta.
class PassoMes extends ConsumerWidget {
  const PassoMes({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(dinheiroDaSemanaProvider);
    if (s == null) return const SemDinheiro();
    final d = s.d, certas = [for (final r in d.plano.receitas) if (r['tipo'] != 'eventual') r], extras = [for (final r in d.plano.receitas) if (r['tipo'] == 'eventual') r];
    String nome(Map r) => '${r['nome'] ?? 'Receita'}';
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      GuiaFala(UnicornType.geronimo, 'O mês já começa com ${reais(d.comeca)} comprometidos.',
          humor: UnicornMood.focus,
          mais: 'Conta fixa, parcela e assinatura já estão comprometidas no dia 1. Eu junto com o que vocês planejaram para os gastos que variam e tiro o dinheiro que entra com certeza. O que faltar precisa vir de freela, fotos ou vendas. O que o vale-alimentação paga fica fora desta conta.'),
      CartaoCuidar(titulo: 'Já começa gasto', filhos: [
        Numero(reais(d.comeca)),
        Par('Contas fixas', reais(d.plano.totalContas)),
        Par('Compras parceladas', reais(s.parceladas)),
        Par('Assinaturas que se repetem', reais(s.totalAssinaturas)),
        if (s.assinaturas.isNotEmpty)
          Theme(
            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: Text('Ver as assinaturas', style: forte.copyWith(color: NBColors.verde)),
              children: [for (final a in s.assinaturas) Par(a.nome, reais(a.valor))],
            ),
          ),
      ]),
      CartaoCuidar(titulo: 'Entra com certeza', filhos: [
        Numero(reais(d.entraCerto)),
        for (final r in certas) Par(nome(r), reais(valorDaReceita(r))),
        if (certas.isEmpty) Text('Nenhuma receita certa neste mês. Dá para pôr em Planejar.', style: NBText.corpo),
      ]),
      CartaoCuidar(titulo: d.precisaDeFreela > 0 ? 'Freela para fechar o mês' : 'O mês fecha sem freela', cor: NBColors.ambarClaro, filhos: [
        if (d.precisaDeFreela > 0) ...[
          Text('Sem mexer no dinheiro que já está guardado', style: apoio),
          Numero(reais(d.precisaDeFreela)),
          Par('Já comprometido e gastos que variam', reais(d.comeca + d.combinado)),
          Par('Menos o que entra com certeza', '− ${reais(d.entraCerto)}'),
          const SizedBox(height: 8),
          BarraProgresso(d.freelaRecebido / d.precisaDeFreela, NBColors.verde),
          const SizedBox(height: 8),
          Text(
              d.faltaDeFreela >= 1
                  ? 'Já entraram ${reais(d.freelaRecebido)}. Faltam ${reais(d.faltaDeFreela)}${d.semanasQueFaltam > 1 ? ', ou ${reais(d.faltaDeFreela / d.semanasQueFaltam)} por semana' : ''}.'
                  : 'Já entraram ${reais(d.freelaRecebido)}. O mês está coberto.',
              style: forte),
        ] else
          Text('O que entra com certeza cobre as contas e os gastos que variam.', style: NBText.corpo),
        if (extras.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text('De onde veio o dinheiro extra', style: forte),
          for (final r in extras) Par(nome(r), reais(valorDaReceita(r))),
        ],
        Text('Só entra aqui o que já foi recebido.', style: apoio),
      ]),
    ]);
  }
}

/// Cada categoria contra o ponto do mês em que estamos.
class PassoVariam extends ConsumerWidget {
  const PassoVariam({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(dinheiroDaSemanaProvider)?.d;
    if (d == null) return const SemDinheiro();
    final ponto = d.hoje.day / d.ultimoDia, resta = d.combinado - d.gasto, rapido = d.combinado > 0 && d.gasto / d.combinado > ponto;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      GuiaFala(
          UnicornType.geronimo,
          humor: rapido ? UnicornMood.thinking : UnicornMood.celebrate,
          d.combinado <= 0
              ? 'Ainda não há combinado para os gastos que variam neste mês.'
              : rapido
                  ? 'O gasto andou um pouco mais rápido que o mês.'
                  : 'O gasto está andando mais devagar que o mês. Muito bom.',
          mais: 'São os gastos que mudam todo mês, como mercado e lazer. A barra mostra quanto do combinado já foi. O risco preto mostra em que ponto do mês estamos. Barra depois do risco: gastou mais rápido que o mês.'),
      CartaoCuidar(filhos: [
        Text('Combinado para o mês: ${reais(d.combinado)}', style: apoio),
        Numero(reais(d.gasto)),
        Text('já gastos até hoje, dia ${d.hoje.day}. ${resta >= 0 ? 'Restam ${reais(resta)}.' : 'Passou ${reais(-resta)}.'}', style: NBText.corpo),
      ]),
      CartaoCuidar(titulo: 'Cada categoria', filhos: [
        Text('O risco preto mostra em que ponto do mês estamos.', style: apoio),
        for (final (:categoria, :passo) in d.categorias)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Par(categoria.nome, passo == PassoDaCategoria.semPlano ? reais(categoria.gasto) : '${reais(categoria.gasto)} de ${reais(categoria.valor)}'),
              BarraComRisco([(passo == PassoDaCategoria.semPlano ? 1 : categoria.gasto / categoria.valor, corDoPasso(passo))], risco: ponto, leitura: '${categoria.nome}: ${_estado(categoria.gasto - categoria.valor, passo)}'),
              Text(_estado(categoria.gasto - categoria.valor, passo), style: apoio),
            ]),
          ),
        if (d.plano.semCategoria >= 1) Padding(padding: const EdgeInsets.only(top: 12), child: Par('Ainda sem categoria', reais(d.plano.semCategoria))),
      ]),
    ]);
  }

  static String _estado(double passou, PassoDaCategoria p) => switch (p) {
        PassoDaCategoria.passou => 'Passou ${reais(passou)}',
        PassoDaCategoria.rapido => 'Mais rápido que o mês',
        PassoDaCategoria.noRitmo => 'No ritmo',
        PassoDaCategoria.semPlano => 'Sem valor combinado',
      };
}
