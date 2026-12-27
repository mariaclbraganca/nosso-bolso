import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/cuidar/alimentos.dart';
import '../../../../core/cuidar/despensa/comidas.dart';
import '../../../../core/providers/casa_provider.dart';
import '../../../../core/providers/comida_provider.dart';
import '../../../../core/providers/cuidar_provider.dart' show Mapa;
import '../../../../core/providers/cupom_provider.dart';
import '../../../../ui/theme/nb_theme.dart';
import '../../pecas/linhas.dart';
import '../../pecas/pecas.dart';
import 'acoes_despensa.dart';
import 'compras.dart';
import 'guia.dart';
import 'ingredientes.dart' show CaixaMarcada;

/// O que entra na despensa a partir do que foi lido e conferido.
Map<String, Mapa> pedidoDoCupom(List<Mapa> itens) => {
      for (final x in itens)
        if (x['on'] == true)
          '${x['chave']}': {
            'tem': true, 'fora': false,
            if (x['quanto'] is num) 'quanto': x['quanto'],
            if (!comidas.containsKey(x['chave'])) ...{'nome': x['nome'], 'grupo': gruposComida.containsKey(x['grupo']) ? x['grupo'] : 'novo'},
          },
    };

/// Outros nomes possíveis para uma linha difícil de ler.
List<MapEntry<String, String>> _opcoes(Mapa x, Casa casa) {
  final nome = '${x['nome']}', nomes = casa.nomes, primeira = limpar(nome).split(RegExp('[ -]')).first;
  final iguais = parecidas(primeira, nomes, fora: ['${x['chave']}'], quantas: 3);
  return [MapEntry('${x['chave']}', nome), ...iguais];
}

/// Uma pergunta por vez: primeiro as dúvidas, depois os alimentos novos, e só
/// então a lista inteira.
class ConferirCupom extends ConsumerWidget {
  const ConferirCupom(this.m, {super.key});
  final MinhaComida m;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.watch(cupomProvider), cupom = ref.read(cupomProvider.notifier), itens = c.itens;
    final d = itens.indexWhere((x) => x['certo'] == false && x['visto'] != true);
    if (d >= 0) return _duvida(ref, cupom, d, itens[d]);
    final v = itens.indexWhere((x) => x['novo'] == true && x['visto'] != true && x['on'] == true && !m.casa.lista.containsKey(x['chave']));
    if (v >= 0) return _novo(cupom, v, itens[v]);
    final n = itens.where((x) => x['on'] == true).length;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const TopoDespensa('Confira o que eu li'),
      GuiaRaposa(
          c.cortado
              ? 'Li ${itens.length} ${itens.length == 1 ? 'alimento' : 'alimentos'}, mas parece que um pedaço do cupom ficou fora da foto.'
              : 'Li ${itens.length} ${itens.length == 1 ? 'alimento' : 'alimentos'}. Tem algum trocado? Toque nele para tirar.',
          feliz: !c.cortado),
      if (c.cortado) Padding(padding: const EdgeInsets.only(bottom: 12), child: BotaoLargo('Fotografar o resto', onTap: () => fotografarCupom(ref, galeria: false, resto: true))),
      CartaoCuidar(filhos: [
        for (final (i, x) in itens.indexed)
          Semantics(
            checked: x['on'] == true,
            child: Linha('${x['nome']}', traco: i > 0, texto: '${x['linha']}', inicio: CaixaMarcada(x['on'] == true), onTap: () => cupom.mudar(i, {'on': x['on'] != true})),
          ),
      ]),
      if (c.fora.isNotEmpty) CartaoCuidar(titulo: 'Não guardei, porque não é comida', filhos: [Text('${junta(c.fora)}.', style: NBText.corpo)]),
      BotaoLargo('Guardar $n na despensa', tipo: TipoBotao.principal, onTap: n == 0
          ? null
          : () {
              final pedido = pedidoDoCupom(itens);
              cupom.limpar();
              guardarCompra(ref, pedido);
            }),
    ]);
  }

  Widget _duvida(WidgetRef ref, CupomNotifier cupom, int i, Mapa x) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const TopoDespensa('Que alimento é este?'),
        const GuiaRaposa('Não consegui entender uma linha do cupom. Toque no nome certo.'),
        CartaoCuidar(filhos: [
          Text('No cupom está assim:', style: apoio),
          Text('${x['linha']}', style: NBText.secao),
          for (final o in _opcoes(x, m.casa))
            BotaoLargo(o.value, onTap: () => cupom.mudar(i, {'visto': o.key != x['chave'] || x['novo'] != true, 'certo': true, 'chave': o.key, 'nome': o.value, 'novo': o.key == x['chave'] && x['novo'] == true, if (o.key != x['chave']) 'quanto': null})),
          LinkCuidar('Não sei: deixar de fora', onTap: () => cupom.mudar(i, {'visto': true, 'on': false})),
        ]),
      ]);

  Widget _novo(CupomNotifier cupom, int i, Mapa x) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const TopoDespensa('Alimento novo'),
        GuiaRaposa('É a primeira vez que ${'${x['nome']}'.toLowerCase()} aparece num cupom.'),
        CartaoCuidar(titulo: 'Guardar ${'${x['nome']}'.toLowerCase()} na sua despensa?', filhos: [
          BotaoLargo('Sim, guardar', tipo: TipoBotao.principal, onTap: () => cupom.mudar(i, {'visto': true})),
          BotaoLargo('Não guardar', onTap: () => cupom.mudar(i, {'visto': true, 'on': false})),
        ]),
      ]);
}
