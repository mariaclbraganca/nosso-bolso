import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/cuidar/plano_alimentar/em_casa.dart';
import '../../../../core/cuidar/plano_alimentar/montar.dart';
import '../../../../core/cuidar/plano_alimentar/trocas.dart';
import '../../../../core/providers/plano_alimentar_provider.dart';
import '../../../../ui/theme/nb_theme.dart';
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

  Widget _opcao(WidgetRef ref, String k, [String aviso = '']) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Opcao('${trocas[k]!.nome}\n${medidaNoPlano(m, k, linha.quantoDe(k))}$aviso', marcada: k == linha.comida, onTap: () => _trocar(ref, k)),
      );

  /// O que tem glúten fica separado e só aparece para quem pediu.
  List<Widget> _comGluten(WidgetRef ref) {
    final l = m.p.comGluten(linha.grupo), casa = m.m.casa.situacao, g = ref.read(guardaPlanoProvider);
    if (l.isEmpty) return const [];
    if (!m.p.comeGluten) return [LinkCuidar('Eu como com glúten mesmo assim', onTap: () => g.verGluten(true))];
    return [
      const SizedBox(height: 12),
      Destaque('Tem glúten',
          cor: NBColors.ambarClaro,
          filho: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('Você contou que glúten faz mal. Eu mostro porque você pediu. Se tem doença celíaca ou alergia, não coma.', style: NBText.corpo),
            const SizedBox(height: 8),
            for (final k in l) _opcao(ref, k, emCasa(k, casa) == EmCasa.tem ? '\nTem em casa' : ''),
            LinkCuidar('Não mostrar mais', onTap: () => g.verGluten(false)),
          ])),
    ];
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final nome = refeicoesPlano[linha.refeicao]!.toLowerCase(), l = opcoesDeTroca(m.p, linha, m.m.casa.situacao);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TopoComida(linha.refeicao == 'ceia' ? 'Trocar $nome' : 'Trocar no $nome', para: TelaComida.plano),
      GuiaRaposa(l.values.expand((x) => x).length < 2
          ? 'Com o que você me contou, só esta comida cabe aqui.'
          : 'No plano está ${trocas[linha.comida]!.nome.toLowerCase()}. ${l.containsKey(EmCasa.tem) ? 'O que tem em casa vem primeiro.' : 'Nenhuma destas está marcada na sua despensa.'} A quantidade já vem certa.'),
      for (final MapEntry(key: e, value: comidas) in l.entries) ...[
        Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 8),
          child: Text(switch (e) { EmCasa.tem => 'Tem em casa', EmCasa.naoSei => 'Não sei se tem em casa', EmCasa.acabou => 'Acabou em casa' }, style: forte),
        ),
        for (final k in comidas) _opcao(ref, k),
      ],
      if (!m.p.comeGluten) Text('O que você não come ou faz mal já ficou de fora.', style: apoio),
      ..._comGluten(ref),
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
        const GuiaRaposa('As comidas do mesmo quadro valem mais ou menos o mesmo, nestas quantidades. Pode trocar uma pela outra.'),
        for (final g in GrupoTroca.values)
          if (m.p.podem(g).isNotEmpty)
            CartaoCuidar(titulo: g.nome, filhos: [
              if (aVontade(m, g)) Text('À vontade, quanto mais variado melhor.', style: apoio),
              for (final k in m.p.podem(g)) ComidaDoPlano(k, medidaTroca(k, 1, semGramas: m.p.semNumeros)),
            ]),
        Text('Medidas aproximadas, conferidas com a tabela brasileira de alimentos (TACO). Macarrão, leite, tapioca, pão sem glúten e grão-de-bico são estimados.', style: apoio),
        BotaoLargo('Voltar ao plano', tipo: TipoBotao.principal, onTap: () => ref.irComida(TelaComida.plano)),
      ]);
}
