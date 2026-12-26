import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/cuidar/alimentos.dart' show junta;
import '../../../core/cuidar/exercicio/adaptacao.dart';
import '../../../core/cuidar/exercicio/andamento.dart';
import '../../../core/cuidar/exercicio/escolha_treino.dart';
import '../../../core/cuidar/exercicio/movimentos.dart';
import '../../../core/cuidar/exercicio/semana_treino.dart' show TreinoFeito;
import '../../../core/providers/comida_provider.dart' show ligado;
import '../../../core/providers/treino_provider.dart';
import '../../../core/services/app_navigator.dart';
import '../../../ui/theme/nb_theme.dart';
import '../../../ui/unicorn/unicorn.dart';
import '../../sheets/comum.dart' show avisar;
import '../pecas/pecas.dart';
import 'acoes_treino.dart';
import 'midia_tela.dart';
import 'navegacao.dart';
import 'pecas_treino.dart';

/// Logo depois da prática, que já está guardada.
class EAgora extends ConsumerWidget {
  const EAgora(this.m, this.feito, {super.key});
  final MeuTreino m;
  final TreinoFeito feito;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const TituloTreino('E agora, como você está?'),
        FalaCuidar.sweet(feito.json['parou'] == true ? 'Parar também é se escutar. O que você fez ficou guardado.' : 'Você cuidou de si hoje.'),
        Escolhas(const {'melhor': 'Melhor', 'igual': 'Igual', 'pior': 'Pior'}, onTap: (v) => ref.dizerComoFicou(m, v)),
      ]);
}

class HojeNao extends ConsumerWidget {
  const HojeNao({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        TituloTreino('Tudo bem', onVoltar: () => Navigator.of(context).maybePop()),
        const FalaCuidar.sweet('Descansar também é cuidado. Amanhã eu pergunto de novo.'),
        BotaoLargo('Mudei de ideia', onTap: ref.perguntarDeNovo),
      ]);
}

/// O cuidado de hoje feito e o que ele muda daqui para a frente.
class FimDeHoje extends ConsumerWidget {
  const FimDeHoje(this.m, this.f, {super.key});
  final MeuTreino m;
  final TreinoFeito f;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mud = [for (final x in (f.json['mud'] as List?) ?? const []) (t: '${x['t']}', q: '${x['q']}', leve: x['l'] == true)];
    final gosto = f.json['gosto'], ad = m.ad;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TituloTreino('Cuidado de hoje feito', onVoltar: () => Navigator.of(context).maybePop()),
      FalaCuidar.sweet(
        switch (f.json['como']) {
          'melhor' => 'Que bom! Vou lembrar que isso faz bem a você.',
          'pior' => 'Obrigada por contar. Amanhã vai mais leve.',
          _ => 'Tudo certo. O efeito aparece com os dias.',
        },
        humor: UnicornMood.celebrate,
      ),
      CartaoCuidar(titulo: f.titulo, filhos: [
        Text(f.json['parou'] == true ? 'Você parou antes do fim, e contou mesmo assim.' : 'Prática completa.', style: NBText.corpo),
        if (gosto == 'bom') Text('Você gostou enquanto fazia. É isso que mais vou repetir.', style: NBText.corpo),
        if (gosto == 'ruim') Text('Não foi agradável, e isso importa. Da próxima vez trago algo diferente.', style: NBText.corpo),
        if (f.json['dificil'] == true && !mud.any((x) => x.leve)) Text('Teve parte difícil. Mantenho igual e observo o próximo treino.', style: NBText.corpo),
      ]),
      PropostaDePasso(m),
      if (mud.isNotEmpty)
        CartaoCuidar(titulo: 'O que muda no próximo treino', filhos: [
          ListaMudancas(mud),
          if (ad.antes != null && mud.any((x) => x.leve)) BotaoLargo('Prefiro como estava', onTap: () => ref.desfazerMudanca(m)),
        ])
      else if (ad.falta.isNotEmpty)
        CartaoCuidar(titulo: 'No próximo treino', filhos: [
          Text('Começo por ${junta([for (final g in ad.falta) nomeDoGrupo[g]!.toLowerCase()])}, que ficou para depois.', style: NBText.corpo),
        ]),
      if (m.perfil.sentadoDemais && !m.perfil.alerta)
        CartaoCuidar(titulo: 'Muito tempo sentado?', filhos: [
          Text('Uma pausa de 1 ou 2 minutos já quebra esse tempo.', style: NBText.corpo),
          BotaoLargo('Fazer uma pausa', onTap: () {
            final a = Andamento(m.escolha, const Sugestao('pausa', '', 2, []))..ajuste = -3;
            if (a.passos.isEmpty) return avisar('Hoje, uma volta curta pela casa já vale como pausa.');
            ref.read(andamentoProvider.notifier).state = a;
            ref.irTreino(TelaTreino.treino);
          }),
        ]),
      if (f.forca && ligado(m.cuidar, 'comida'))
        CartaoCuidar(titulo: 'A Alimentação já sabe', filhos: [
          Text('Hoje teve força, então a sugestão leva proteína do que tem em casa.', style: NBText.corpo),
          BotaoLargo('Ver a sugestão', onTap: () => abrirDestino(Destino.alimentacao)),
        ]),
      CartaoCuidar(filhos: [Text('A família vê só: "cuidou de si hoje".', style: NBText.corpo)]),
      LinkCuidar('Quero fazer mais uma', onTap: ref.perguntarDeNovo),
    ]);
  }
}

/// Movimento novo: o app propõe, a pessoa decide.
class PropostaDePasso extends ConsumerWidget {
  const PropostaDePasso(this.m, {super.key});
  final MeuTreino m;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final novo = ref.watch(passoNovoProvider), g = m.ad.propostas.firstOrNull;
    if (novo != null) {
      return CartaoCuidar(titulo: 'Passo novo liberado', filhos: [
        Text('${movimentos[passosDoGrupo[novo]![m.ad.grupos[novo]!.passo]]!.nome} entra no próximo treino. Se ficar difícil, a gente volta.', style: NBText.corpo),
      ]);
    }
    if (g == null) return const SizedBox.shrink();
    final l = passosDoGrupo[g]!, p = m.ad.grupos[g]!.passo;
    if (p + 1 >= l.length) return const SizedBox.shrink();
    return CartaoCuidar(titulo: 'Pronto para um passo novo?', filhos: [
      Text('${nomeDoGrupo[g]}: você firmou ${movimentos[l[p]]!.nome}. O próximo é ${movimentos[l[p + 1]]!.nome}, com poucas repetições.', style: NBText.corpo),
      const SizedBox(height: 10),
      Center(child: SizedBox(width: 180, child: Moldura(proporcao: 1, filho: FigurasMovimento(l[p + 1], posicao: 1)))),
      BotaoLargo('Quero tentar', tipo: TipoBotao.principal, onTap: () {
        m.ad.aceitarPasso(g);
        ref.guardarAd(m);
        ref.read(passoNovoProvider.notifier).state = g;
      }),
      BotaoLargo('Ainda não', onTap: () {
        m.ad.recusarPasso(g);
        ref.guardarAd(m);
      }),
    ]);
  }
}
