import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/cuidar/alimentos.dart' show junta;
import '../../core/providers/casa_provider.dart';
import '../../core/providers/reuniao_provider.dart';
import '../../ui/theme/nb_theme.dart';
import '../../ui/unicorn/unicorn.dart';
import '../cuidar/alimentacao/despensa/acoes_despensa.dart';
import '../cuidar/pecas/tela_simples.dart';
import 'passos.dart';

const _grupos = [('Natural', NBColors.verde, Colors.white), ('Simples', Color(0xFFF2C76B), NBColors.tinta), ('Industrializada', NBColors.estouro, Colors.white)];

/// Os cupons da semana em três grupos. Nada de peso nem de caloria.
class PassoComida extends ConsumerWidget {
  const PassoComida({super.key});

  Widget _linha(String nome, List<int> l) {
    final t = l.fold(0, (a, b) => a + b);
    return Semantics(
      label: '$nome: ${[for (final (i, n) in l.indexed) '$n ${_grupos[i].$1.toLowerCase()}'].join(', ')}',
      excludeSemantics: true,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(t == 0 ? '$nome: nenhum cupom guardado' : '$nome: $t comidas', style: apoio),
        if (t > 0)
          Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 12),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Row(children: [
                for (final (i, n) in l.indexed)
                  if (n > 0)
                    Expanded(
                      flex: n < t * .12 ? (t * .12).ceil() : n,
                      child: Container(margin: EdgeInsets.only(left: i == 0 ? 0 : 2), height: 38, alignment: Alignment.center, color: _grupos[i].$2, child: Text('$n', style: NBText.rotulo.copyWith(color: _grupos[i].$3))),
                    ),
              ]),
            ),
          ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = ref.watch(reuniaoProvider).valueOrNull ?? const Reuniao({});
    if (!r.lida) return const SemServidor();
    final casa = ref.watch(casaProvider).valueOrNull, agora = r.comida, antes = r.comidaAntes;
    final total = agora.fold(0, (a, b) => a + b), temAntes = antes.any((x) => x > 0), caiu = temAntes && agora[2] < antes[2];
    final naLista = casa?.levar('alface') ?? false;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      GuiaFala(
          UnicornType.raposa,
          humor: caiu ? UnicornMood.celebrate : UnicornMood.wave,
          total == 0
              ? 'Não achei cupom de mercado nesta semana. Com a foto do cupom, eu conto as comidas para vocês.'
              : caiu
                  ? 'As comidas industrializadas caíram de ${antes[2]} para ${agora[2]}. Vocês estão cuidando bem da casa.'
                  : agora[2] == 0
                      ? 'Nenhuma comida industrializada nesta semana. Que beleza!'
                      : 'De $total comidas, ${agora[0]} são naturais. Vamos ver juntos?',
          mais: 'Leio os cupons da semana e separo a comida em três grupos. Natural: arroz, feijão, ovo, fruta. Simples: pão e queijo. Industrializada: salgadinho, refrigerante, embutido. Não falo de peso nem de caloria.'),
      CartaoCuidar(filhos: [
        _linha('Semana passada', antes),
        _linha('Esta semana', agora),
        for (final (n, cor, _) in _grupos) Legenda(cor, n),
      ]),
      if (total > 0 && !r.temFolha)
        CartaoCuidar(titulo: 'O que faltou no carrinho', filhos: [
          Text('Não vi folha verde nos cupons. Alface e couve combinam com o que vocês já comem.', style: NBText.corpo),
          BotaoLargo(naLista ? 'Alface já está na lista' : 'Pôr alface na lista de compras',
              onTap: naLista || casa == null ? null : () => marcarAlimentos(ref, {'alface': {'tem': null, 'levar': true}}, 'Alface foi para a lista de compras.')),
        ]),
      if (r.estragou.isNotEmpty)
        CartaoCuidar(titulo: 'O que estragou', filhos: [Text('${junta(r.estragou)}. Comprar um pouco menos na próxima vez já resolve.', style: NBText.corpo)]),
    ]);
  }
}

class PassoCorpo extends ConsumerWidget {
  const PassoCorpo({super.key});

  Widget _conta(int n, String um, String varios) => Expanded(
        child: Column(children: [
          Text('$n', style: NBText.tituloTela.copyWith(fontSize: 28)),
          FittedBox(fit: BoxFit.scaleDown, child: Text(n == 1 ? um : varios, style: apoio)),
        ]),
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = ref.watch(reuniaoProvider).valueOrNull ?? const Reuniao({}), m = r.movimento;
    void mostrar(bool sim) => tentar(() => ref.read(reuniaoProvider.notifier).mostrarMinhaSemana(sim));
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (r.lida) ...[
        GuiaFala(UnicornType.happy, humor: m.total == 0 ? UnicornMood.wave : UnicornMood.celebrate,
            m.total == 0 ? 'Nenhum movimento marcado nesta semana. Uma volta no quarteirão já conta.' : 'A casa toda se mexeu ${m.total} ${m.total == 1 ? 'vez' : 'vezes'} nesta semana.',
            mais: 'Treino, humor e respostas de saúde são de cada pessoa. Aqui aparece só a soma da casa. O resumo de alguém só aparece se a própria pessoa tocar em mostrar.'),
        CartaoCuidar(titulo: 'A casa toda junta', filhos: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [_conta(m.treinos, 'treino', 'treinos'), const SizedBox(width: 6), _conta(m.caminhadas, 'caminhada', 'caminhadas'), const SizedBox(width: 6), _conta(m.bicicleta, 'bicicleta', 'bicicleta')]),
          const SizedBox(height: 8),
          Text('Aqui é só a soma. Ninguém vê o treino, o humor ou a saúde de outra pessoa.', style: apoio),
        ]),
      ] else
        const SemServidor(),
      const GuiaFala(UnicornType.rabbit, 'Uma pergunta para cada um responder em voz alta, se quiser: o que ajudou você nesta semana?', humor: UnicornMood.love),
      Text('O aplicativo não grava a resposta. Quem não quiser falar pode só ouvir.', style: apoio),
      const SizedBox(height: 14),
      if (r.lida)
        r.mostroMinhaSemana
            ? CartaoCuidar(titulo: 'Seu resumo está aparecendo', filhos: [
                Text('A família vê: ${r.eu.texto}. Só isso aparece.', style: NBText.corpo),
                BotaoLargo('Esconder o meu resumo', onTap: () => mostrar(false)),
              ])
            : CartaoCuidar(titulo: 'Quer mostrar a sua semana?', filhos: [
                Text('Vai aparecer só: ${r.eu.texto}.', style: NBText.corpo),
                BotaoLargo('Mostrar a minha semana', onTap: () => mostrar(true)),
              ]),
      for (final o in r.outros) CartaoCuidar(titulo: o.nome.split(' ').first, filhos: [Text(o.movimento.texto, style: NBText.corpo)]),
    ]);
  }
}
