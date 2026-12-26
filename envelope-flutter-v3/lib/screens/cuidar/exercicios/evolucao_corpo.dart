import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/cuidar/exercicio/evolucao.dart';
import '../../../core/cuidar/exercicio/movimentos.dart';
import '../../../core/providers/treino_provider.dart';
import '../../../ui/theme/nb_theme.dart';
import '../pecas/folha.dart';
import '../pecas/linhas.dart';
import '../pecas/pecas.dart';
import 'acoes_treino.dart';
import 'corpo.dart';
import 'evolucao_tela.dart' show vezesPorGrupo;
import 'fotos_evolucao.dart';
import 'linha_medida.dart';
import 'pecas_treino.dart';

class EvolucaoCorpo extends ConsumerStatefulWidget {
  const EvolucaoCorpo(this.m, {super.key});
  final MeuTreino m;

  @override
  ConsumerState<EvolucaoCorpo> createState() => _EvolucaoCorpoState();
}

class _EvolucaoCorpoState extends ConsumerState<EvolucaoCorpo> {
  String _viu = '';
  MeuTreino get m => widget.m;

  Future<void> _comoFoi(String v) async {
    setState(() => _viu = v);
    if (v != 'mal') return;
    final sim = await abrirFolha<bool>(context, 'Que bom que você contou', (c, _) => [
          Text('Seu corpo não é uma nota. Quer que eu guarde essa parte e mostre só sua força e como você se sente?', style: NBText.corpo),
          BotaoLargo('Sim, esconder', tipo: TipoBotao.principal, onTap: () => Navigator.pop(c, true)),
          BotaoLargo('Deixar como está', onTap: () => Navigator.pop(c)),
          Text('Nada é apagado. Dá para voltar em Sobre mim.', style: apoio),
        ]);
    if (sim != true || !mounted) return;
    ref.mudarTreino({'quer': {'med': false, 'foto': false, 'peso': false}});
    setState(() => _viu = '');
  }

  @override
  Widget build(BuildContext context) {
    final vezes = vezesPorGrupo(m.ad.grupos), l = m.retratos, quer = m.quer, fase = faseDaSemana(m.numeroSemana);
    final ks = [for (final k in m.medidasQueQuer) if (serieDe(l, k).isNotEmpty) k];
    final ordem = passosDoGrupo.keys.toList()..sort((a, b) => vezes[b]!.compareTo(vezes[a]!));
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      FalaCuidar.sweet(fase == 0 ? 'Por fora ainda muda pouco, e é assim mesmo. Por dentro já começou.' : 'Agora o espelho começa a acompanhar o que seus treinos já mostravam.'),
      CartaoCuidar(titulo: 'Músculos que você treinou', filhos: [
        MapaMusculos(vezes),
        for (final g in ordem) Linha(nomeDoGrupo[g]!, fim: Text('${vezes[g]} ${vezes[g] == 1 ? 'treino' : 'treinos'}', style: forte)),
      ]),
      CartaoCuidar(titulo: 'O que esperar do corpo', filhos: [
        for (final (i, f) in fasesDoCorpo.indexed) ...[
          Linha(f.$1, texto: f.$2, traco: i > 0),
          if (i == fase) const Align(alignment: Alignment.centerLeft, child: Padding(padding: EdgeInsets.only(bottom: 8), child: Selo('Você está aqui'))),
        ],
      ]),
      if (ks.isNotEmpty)
        CartaoCuidar(titulo: 'Suas medidas', filhos: [
          for (final k in ks) ...[
            const SizedBox(height: 8),
            Text('${medidas[k]!.$1}, em ${medidas[k]!.$2}', style: forte),
            LinhaDaMedida(k, serieDe(l, k)),
            Text(leituraDaMedida(l, k), style: NBText.corpo),
          ],
          const SizedBox(height: 6),
          Text('Compare só com você. Aqui não há número certo nem errado.', style: apoio),
          BotaoLargo('Ver todos os registros', onTap: () => _registros(context, l)),
        ]),
      if (quer['foto']!) FotosDaEvolucao(m),
      if (ks.isNotEmpty || quer['foto']!)
        CartaoCuidar(titulo: 'Como foi ver isso?', filhos: [
          Escolhas(const {'bem': 'Me fez bem', 'tanto': 'Tanto faz', 'mal': 'Me fez mal'}, marcada: _viu, onTap: _comoFoi),
        ]),
      if (!quer['med']! || !quer['foto']!)
        CartaoCuidar(titulo: 'Quer acompanhar por fora também?', filhos: [
          if (m.perfil.peso >= 2) ...[
            Text('Por enquanto, sugiro deixar isso de lado. Suas respostas mostram semanas pesadas, e cuidar de como você se sente vem primeiro.', style: NBText.corpo),
            const SizedBox(height: 6),
            Text('Se quiser mesmo assim, ligue em Sobre mim.', style: apoio),
          ] else ...[
            Text('É opcional. O app evolui o treino igual, com ou sem isso.', style: NBText.corpo),
            if (!quer['med']!) BotaoLargo('Usar medidas com fita', onTap: () => ref.mudarTreino({'quer': {...quer, 'med': true}})),
            if (!quer['foto']!) BotaoLargo('Usar fotos', onTap: () => ref.mudarTreino({'quer': {...quer, 'foto': true}})),
          ],
        ]),
    ]);
  }

  Future<void> _registros(BuildContext context, List<Retrato> l) {
    final quer = m.medidasQueQuer;
    return abrirFolha(context, 'Seus registros', (c, _) => [
          for (final r in l)
            if (quer.any((k) => r.medidas[k] != null))
              Linha('Semana ${r.semana}', texto: [for (final k in quer) if (r.medidas[k] != null) '${medidas[k]!.$1} ${numero(r.medidas[k]!)} ${medidas[k]!.$2}'].join('. ')),
          BotaoLargo('Fechar', onTap: () => Navigator.pop(c)),
        ]);
  }
}
