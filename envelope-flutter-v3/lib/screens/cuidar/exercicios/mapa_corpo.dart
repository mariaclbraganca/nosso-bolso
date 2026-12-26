import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/cuidar/alimentos.dart' show junta;
import '../../../core/cuidar/exercicio/perguntas.dart';
import '../../../core/providers/treino_provider.dart';
import '../../../ui/theme/nb_theme.dart';
import '../pecas/linhas.dart';
import '../pecas/pecas.dart';
import 'entrevista.dart' show festa;
import 'navegacao.dart';
import 'pecas_treino.dart';

/// O que a descoberta mostrou, sem nota.
class MapaDoCorpo extends ConsumerWidget {
  const MapaDoCorpo(this.m, {super.key});
  final MeuTreino m;
  static const _niveis = ['Vamos fortalecer', 'Bom começo', 'Pronto para subir'];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(descobertaProvider), p = m.perfil, l = [for (final t in testesDoCorpo) if (d.niveis[t.$1] != null) t];
    final bons = [for (final t in l) if (d.niveis[t.$1]! >= 0) t.$2.toLowerCase()], fracos = [for (final t in l) if (d.niveis[t.$1]! < 0) t.$2];
    final antes = p.sentarComeco, agora = d.vezes;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const TituloTreino('O mapa do seu corpo'),
      FalaCuidar.happy(
        bons.isNotEmpty
            ? 'Olha só o que já funciona: ${junta(bons)}.'
            : l.isNotEmpty
                ? 'Você começou, e agora temos um ponto de partida.'
                : 'Sem problema. Descubro com você aos poucos, durante os treinos.',
        humor: festa,
      ),
      if (l.isNotEmpty)
        CartaoCuidar(filhos: [
          for (final (i, t) in l.indexed)
            Linha(t.$2,
                traco: i > 0,
                texto: '${_niveis[d.niveis[t.$1]! + 1]}${t.$1 == 'pernas' ? ', $agora vezes em 30 segundos' : ''}',
                selo: Selo('▮' * (d.niveis[t.$1]! + 2), tom: d.niveis[t.$1]! < 0 ? 1 : 0)),
        ]),
      if (m.numeroSemana > 2 && antes > 0 && d.niveis.containsKey('pernas'))
        CartaoCuidar(titulo: 'Antes e agora', filhos: [
          Text('Sentar e levantar: $antes no começo, $agora hoje.', style: forte),
          Text(agora > antes ? 'Suas pernas estão mais fortes.' : agora == antes ? 'Você manteve sua força, e isso também conta.' : 'Hoje saiu menos. Um dia só não diz tudo.', style: NBText.corpo),
        ]),
      Text('Compare só com você.${m.numeroSemana < 12 ? ' Na semana 12 fazemos de novo.' : ''}', style: apoio),
      if (fracos.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text('${junta(fracos)}: vão aparecer primeiro nos seus treinos.', style: NBText.corpo)),
      m.numeroSemana > 2
          ? BotaoLargo('Ver minha evolução', tipo: TipoBotao.principal, onTap: () => ref.irTreino(TelaTreino.evolucao))
          : BotaoLargo('Ver meu começo', tipo: TipoBotao.principal, onTap: () => ref.irTreino(TelaTreino.comeco)),
    ]);
  }
}
