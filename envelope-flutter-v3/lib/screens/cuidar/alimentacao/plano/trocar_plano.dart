import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/cuidar/plano_alimentar/em_casa.dart';
import '../../../../core/cuidar/plano_alimentar/montar.dart';
import '../../../../core/cuidar/plano_alimentar/trocas.dart';
import '../../../../core/providers/plano_alimentar_provider.dart';
import '../../../sheets/comum.dart' show avisar;
import '../../pecas/linhas.dart';
import '../../pecas/pecas.dart';
import '../despensa/guia.dart';
import '../navegacao.dart';
import 'linha_plano.dart';

/// As comidas que valem o mesmo que a escolhida, já com a quantidade certa.
class TrocarNoPlano extends ConsumerWidget {
  const TrocarNoPlano(this.m, this.linha, {super.key});
  final MeuPlano m;
  final LinhaPlano linha;

  void _trocar(WidgetRef ref, String k) {
    final g = ref.read(guardaPlanoProvider), antes = m.trocas[linha.id];
    g.trocar(linha.id, k);
    ref.irComida(TelaComida.plano);
    avisar('Troquei por ${trocas[k]!.nome.toLowerCase()}.', desfazer: () => g.trocar(linha.id, antes));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final casa = m.m.casa.situacao, podem = m.p.podem(linha.grupo), nome = refeicoesPlano[linha.refeicao]!.toLowerCase();
    final l = [for (final e in const [EmCasa.tem, EmCasa.naoSei, EmCasa.acabou]) for (final k in podem) if (emCasa(k, casa) == e) k];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TopoComida(linha.refeicao == 'ceia' ? 'Trocar $nome' : 'Trocar no $nome', para: TelaComida.plano),
      GuiaRaposa(l.length > 1
          ? 'Hoje está ${trocas[linha.comida]!.nome.toLowerCase()}. Toque em outra comida. A quantidade já vem certa.'
          : 'Com o que você me contou, só esta comida cabe aqui.'),
      for (final k in l)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Opcao('${trocas[k]!.nome}\n${medidaNoPlano(m, k, linha.porcoes)}${switch (emCasa(k, casa)) { EmCasa.tem => '\nTem em casa', EmCasa.acabou => '\nAcabou em casa', _ => '' }}', marcada: k == linha.comida, onTap: () => _trocar(ref, k)),
        ),
      Text('O que você não come ou faz mal já ficou de fora.', style: apoio),
    ]);
  }
}

/// Todos os grupos, com o tamanho de uma porção de cada comida.
class ListaDeTrocas extends ConsumerWidget {
  const ListaDeTrocas(this.m, {super.key});
  final MeuPlano m;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const TopoComida('Lista de trocas', para: TelaComida.plano),
        const GuiaRaposa('Dentro do mesmo grupo, uma porção de cada comida vale mais ou menos o mesmo. Pode trocar uma pela outra.'),
        for (final g in GrupoTroca.values)
          if (m.p.podem(g).isNotEmpty)
            CartaoCuidar(titulo: g.nome, filhos: [
              if (aVontade(m, g)) Text('À vontade, quanto mais variado melhor.', style: apoio),
              for (final k in m.p.podem(g)) ComidaDoPlano(k, '1 porção: ${medidaTroca(k, 1, semGramas: m.p.semNumeros)}'),
            ]),
        Text('Medidas aproximadas, conferidas com a tabela brasileira de alimentos (TACO). Macarrão, leite, tapioca e grão-de-bico são estimados.', style: apoio),
        BotaoLargo('Voltar ao plano', tipo: TipoBotao.principal, onTap: () => ref.irComida(TelaComida.plano)),
      ]);
}
