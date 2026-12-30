import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/core/cuidar/alimentos.dart';
import 'package:nosso_bolso_v3/core/cuidar/cupom_comida.dart';
import 'package:nosso_bolso_v3/core/cuidar/horarios.dart';
import 'package:nosso_bolso_v3/screens/cuidar/alimentacao/navegacao.dart';
import 'apoio_comida.dart';

Map<String, dynamic> _item(String n, {int? g, num q = 1, bool ml = false}) => {'nome': n, 'gramas': g, 'quantidade': q, 'ml': ml};
Map<String, dynamic> _cupom(List itens, {String hora = '00:00', String? data, List fora = const []}) =>
    {'leu': true, 'itens': {}, 'gramas': {}, 'outros': [], 'cupom': {'data': data ?? diaTexto(), 'hora': hora, 'itens': itens, 'fora': fora}};
const _biscoito = {
  'nome': 'biscoito de queijo', 'plural': 'biscoitos de queijo', 'quantidade': null, 'conta': false, 'gramas': 999, 'cada': 30, 'varia': true, 'tamanhos': [20, 30, 45],
  'chave': '', 'kcal': 363, 'estimada': true, 'parecido': 'Pão, de queijo, assado', 'grupo': 'graos', 'contem': ['leite', 'ovo'],
};
const _banana = {'nome': 'banana', 'plural': 'bananas', 'gramas': 180, 'chave': 'banana', 'kcal': 92, 'grupo': 'fruta', 'contem': []};

void main() {
  final onze = DateTime(2026, 12, 30, 11);
  ApiFalsa pronta({Map<String, dynamic>? p}) => ApiFalsa(p: p ?? respondido(comida: {'kcal': true}), d: [{'data': diaTexto(), 'refeicoes': const []}])..casaTem = casaCheia();
  Map guardada(ApiFalsa a) => (((a.ultima('dia') as (String, Map)).$2)['refeicoes'] as List).single as Map;

  Future<void> fotografar(WidgetTester t) async {
    await tocar(t, find.text('Registrar'));
    await tocar(t, find.text('Fotografar o prato ou o cupom'));
    await tocar(t, find.text('Abrir a câmera'));
    await assentar(t);
  }

  test('a hora do cupom sugere a refeição, só se é de hoje e já passou', () {
    CupomComida c(String h, String d) => CupomComida.ler(_cupom([_item('pão')], hora: h, data: d)['cupom'])!;
    expect(c('08:10', '2026-12-30').refeicao(onze), refeicoes[0]);
    expect(c('08:10', '2026-12-29').refeicao(onze), isNull);
    expect(c('19:00', '2026-12-30').horaValida(onze), '');
    expect(c('', '').refeicao(onze), isNull);
    expect(c('08:10', '').refeicao(onze), refeicoes[0]);
    expect(CupomComida.ler(null), isNull);
  });

  test('o peso do papel vira frase; saco grande e item sem peso não inventam', () {
    expect(const ItemCupom('biscoito de queijo', gramas: 140).frase(.5), '70 g de biscoito de queijo');
    expect(const ItemCupom('suco', gramas: 300, ml: true).peso, '300 ml');
    expect(const ItemCupom('arroz', gramas: 5000).peso, '5 kg');
    expect(const ItemCupom('arroz', gramas: 5000).frase(1), 'arroz');
    expect(const ItemCupom('coxinha').frase(.5), '0,5 coxinha');
  });

  testWidgets('cupom de um item: comi tudo guarda o peso do papel e não mexe na despensa', (t) async {
    final a = AparelhoFalso(), api = pronta()..foto = _cupom([_item('biscoito de queijo', g: 140)])..texto = {'leu': true, 'itens': [_biscoito]};
    final c = await abrirComida(t, api, aparelho: a);
    await fotografar(t);
    expect(c.read(telaComidaProvider), TelaComida.cupomPrato);
    expect(a.apagadas, isNotEmpty); // a foto do cupom não fica
    expect(find.textContaining('R\$'), findsNothing);
    await tocar(t, find.text('Comi tudo: 140 g'));
    expect(api.ultima('texto'), '140 g de biscoito de queijo');
    expect(c.read(telaComidaProvider), TelaComida.prato);
    expect(find.textContaining('O peso veio do cupom'), findsOneWidget);
    await tocar(t, find.text('Guardar'));
    final r = guardada(api);
    expect((r['g'] as Map).values.single, 140); // o papel vale mais que os 999 da IA
    expect((r['b'] as List).length, 1);
    expect(r['q'], 'Lanche'); // 00:00
    expect(r['h'], '00:00');
    expect(find.text('Acabou algum destes?'), findsNothing);
    expect(api.nomes, isNot(contains('alimentos')));
  });

  testWidgets('metade, e trocar a refeição', (t) async {
    final api = pronta()..foto = _cupom([_item('biscoito de queijo', g: 140)])..texto = {'leu': true, 'itens': [_biscoito]};
    final c = await abrirComida(t, api);
    await fotografar(t);
    await tocar(t, find.text('Jantar'));
    await tocar(t, find.text('Comi metade: 70 g'));
    expect(c.read(pratoProvider)!.qual, 'Jantar');
    await tocar(t, find.text('Guardar'));
    expect((guardada(api)['g'] as Map).values.single, 70);
    expect(guardada(api)['h'], isNot('00:00'));
  });

  testWidgets('vários itens: nada vem marcado e só entra o que a pessoa marcou', (t) async {
    final api = pronta()
      ..foto = _cupom([_item('biscoito de queijo', g: 140), _item('banana', g: 180), _item('arroz', g: 5000)], fora: ['detergente'])
      ..texto = {'leu': true, 'itens': [_banana]};
    final c = await abrirComida(t, api);
    await fotografar(t);
    expect(find.text('Marque o que comeu'), findsOneWidget);
    expect(find.textContaining('não é comida: detergente'), findsOneWidget);
    await tocar(t, find.text('Banana'));
    await tocar(t, find.text('Continuar com 1'));
    expect(api.ultima('texto'), '180 g de banana');
    expect(c.read(pratoProvider)!.itens.keys, ['banana']);
  });

  testWidgets('sem a IA das calorias, o peso do cupom não se perde', (t) async {
    final api = pronta()..foto = _cupom([_item('biscoito de queijo', g: 140)]);
    final c = await abrirComida(t, api);
    await fotografar(t);
    await tocar(t, find.text('Comi tudo: 140 g'));
    final p = c.read(pratoProvider)!;
    expect(alimentos[p.itens.keys.single]!.nome, 'Biscoito de queijo');
    expect(p.semIA, isTrue);
    await tocar(t, find.text('Guardar'));
    expect((guardada(api)['g'] as Map).values.single, 140);
  });

  testWidgets('quem não quer números não vê gramas', (t) async {
    final api = pronta(p: respondido(saude: const ['comer']))..foto = _cupom([_item('biscoito de queijo', g: 140)]);
    await abrirComida(t, api);
    await fotografar(t);
    expect(find.textContaining('140'), findsNothing);
    expect(find.text('Comi outra quantidade'), findsNothing);
    expect(find.text('Comi tudo'), findsOneWidget);
  });

  testWidgets('cupom ilegível oferece os três caminhos', (t) async {
    final c = await abrirComida(t, pronta()..foto = _cupom(const []));
    await fotografar(t);
    expect(c.read(telaComidaProvider), TelaComida.fotoCaiu);
    for (final x in ['Fotografar de novo', 'Escrever o que comi', 'Montar tocando nos alimentos']) {
      expect(find.text(x), findsOneWidget);
    }
  });

  for (final (l, x) in [(320.0, 1.5), (390.0, 1.0)]) {
    testWidgets('cabe em $l com letra $x', (t) async {
      final api = pronta()..foto = _cupom([_item('biscoito de queijo', g: 140), _item('suco de laranja', g: 300, ml: true)], data: '2026-01-02');
      await abrirComida(t, api, largura: l, texto: x);
      await fotografar(t);
      expect(find.textContaining('O cupom é de 2/1'), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }
}
