import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/core/cuidar/alimentos.dart';
import 'package:nosso_bolso_v3/core/cuidar/comida_lida.dart';
import 'package:nosso_bolso_v3/core/cuidar/conta_calorias.dart';
import 'package:nosso_bolso_v3/core/providers/comida_provider.dart';
import 'package:nosso_bolso_v3/screens/cuidar/alimentacao/navegacao.dart';
import 'apoio_comida.dart';

const _biscoito = {
  'nome': 'biscoito de queijo', 'plural': 'biscoitos de queijo', 'quantidade': 5, 'conta': true, 'gramas': null, 'cada': 30, 'varia': true, 'tamanhos': [20, 30, 45],
  'chave': '', 'kcal': 363, 'estimada': true, 'parecido': 'Pão, de queijo, assado', 'grupo': 'graos', 'contem': ['leite', 'ovo'],
};
const _chave = 'x_biscoito-de-queijo_363';

void main() {
  test('sem a IA, o app não troca o que não conhece por outra comida', () {
    for (final t in ['5 biscoitos de queijo', '2 pães de queijo', 'bolacha recheada']) {
      expect(entender(t).itens, isEmpty, reason: t);
      expect(entender(t).nao, [t]);
    }
    expect(entender('1 pão com queijo').itens.keys, containsAll(['pao', 'queijo']));
  });

  test('o nome fica, e a comida exata da tabela do app continua sendo ela', () {
    final b = ComidaLida.de(_biscoito);
    expect(b.rotulo, '5 biscoitos de queijo');
    expect(b.precisaPerguntar(null), isTrue);
    expect(b.precisaPerguntar((g: 36, pesado: true)), isFalse);
    final x = b.noPrato((g: 36, pesado: true));
    expect((x.k, gramas(x.k, x.v), x.pesado), (_chave, 180, true));
    final arroz = ComidaLida.de({'nome': 'arroz', 'chave': 'arroz', 'kcal': 128});
    expect(arroz.noPrato(null), (k: 'arroz', v: 4.0, pesado: false));
    expect(ComidaLida.de({'nome': 'cenoura', 'chave': 'legumes', 'kcal': 34}).noPrato(null).k, startsWith('x_cenoura'));
    expect(nomeLido([b, ComidaLida.de({'nome': 'café', 'chave': 'cafe', 'kcal': 9})]), '5 biscoitos de queijo e café');
  });

  test('guardar e ler de volta traz nome, grupo e calorias', () {
    final x = ComidaLida.de(_biscoito).noPrato((g: 36, pesado: true)), j = guardarItens({x.k: x.v});
    alimentos.remove(_chave);
    expect(itensDe(j['i'], j['g']), isEmpty, reason: 'celular antigo ignora');
    final volta = itensDe(j['i'], j['g'], j['x']);
    expect(gramas(_chave, volta[_chave]!), 180);
    expect(alimentos[_chave]!.nome, 'Biscoito de queijo');
    expect(gruposDe(volta), {Grupo.graos});
    expect(contem(volta, ['ovo', 'gluten']), ['ovo']);
  });

  test('um número só, com margem menor quando o peso é certo', () {
    final x = ComidaLida.de(_biscoito).noPrato((g: 36, pesado: true)), itens = {x.k: x.v};
    final certo = ContaCalorias.doPrato(itens, {x.k}), noOlho = ContaCalorias.doPrato(itens, const {});
    expect(certo.texto, 'Cerca de 650 calorias');
    expect(certo.varia, 'Pode variar de 520 a 780');
    expect(noOlho.erro, greaterThan(certo.erro));
    final dia = ContaCalorias.somar([certo, certo]);
    expect(dia.kcal, closeTo(1306.8, .1));
    expect(dia.erro, lessThan(certo.erro * 2));
    final s = const ComidaLida('xilofone').noPrato(null);
    expect(ContaCalorias.doPrato({s.k: s.v}, const {}).texto, 'Sem calorias');
  });

  testWidgets('escrever: pergunta o tamanho uma vez, guarda o nome e lembra o peso', (t) async {
    final api = ApiFalsa(p: respondido(comida: {'kcal': true}), d: [{'data': diaTexto(), 'refeicoes': <dynamic>[]}])
      ..casaTem = casaCheia()
      ..texto = {'leu': true, 'itens': [_biscoito]};
    final c = await abrirComida(t, api);
    Future<void> escrever() async {
      await tocar(t, find.text('Registrar').last);
      await tocar(t, find.text('Escrever'));
      await t.enterText(find.byType(TextField), '5 biscoitos de queijo, tamanho padrão');
      await tocar(t, find.text('Continuar'));
      await assentar(t);
    }

    await escrever();
    expect(find.text('Cada um parece com qual?'), findsOneWidget);
    await t.enterText(find.byType(TextField), '180');
    await tocar(t, find.text('Usar este peso'));
    await assentar(t);
    expect(find.text('Cerca de 650 calorias'), findsOneWidget);
    expect(find.text('5 biscoitos de queijo'), findsOneWidget);
    expect(find.text('Cerca de 36 g cada, como você me disse'), findsOneWidget);
    await tocar(t, find.text('Guardar'));
    final r = (((api.ultima('dia') as (String, Map)).$2)['refeicoes'] as List).single as Map;
    expect(r['t'], '5 biscoitos de queijo');
    expect(r['g'], {_chave: 180});
    expect(r['b'], [_chave]);
    expect((r['x'] as Map).keys, [_chave]);
    expect(find.text('Hoje, até agora'), findsOneWidget);
    expect(find.textContaining('Da próxima vez, já sei o peso do seu biscoito de queijo.'), findsOneWidget);

    await escrever();
    expect(find.text('Cada um parece com qual?'), findsNothing, reason: 'já sabe o peso');
    expect(c.read(telaComidaProvider), TelaComida.prato);
    expect(c.read(minhaComidaProvider)!.pesos['biscoito-de-queijo'], (g: 36.0, pesado: true));
  });

  testWidgets('sem a IA avisa; com ela, o que não conhece não vira outra comida', (t) async {
    final api = ApiFalsa(p: respondido(), d: [{'data': diaTexto(), 'refeicoes': <dynamic>[]}])..casaTem = casaCheia();
    final c = await abrirComida(t, api);
    Future<void> escrever(String x) async {
      c.read(telaComidaProvider.notifier).state = TelaComida.hoje;
      c.read(pratoProvider.notifier).state = null;
      await assentar(t);
      await tocar(t, find.text('Registrar').last);
      await tocar(t, find.text('Escrever'));
      await t.enterText(find.byType(TextField), x);
      await tocar(t, find.text('Continuar'));
      await assentar(t);
    }

    await escrever('arroz e 5 biscoitos de queijo');
    expect(find.textContaining('Estou sem a IA agora'), findsOneWidget);
    expect(find.textContaining('Não reconheci: 5 biscoitos de queijo'), findsOneWidget);
    api.texto = {'leu': true, 'itens': [{'nome': 'arroz', 'chave': 'arroz', 'kcal': 128}, {'nome': 'xilofone', 'plural': 'xilofones', 'quantidade': 3, 'conta': true}]};
    await escrever('arroz e 3 xilofones');
    expect(find.textContaining('Estou sem a IA'), findsNothing);
    expect(find.textContaining('Não conheço “Xilofone”. Não vou trocar'), findsOneWidget);
    expect(find.text('3 xilofones'), findsOneWidget);
    expect(find.text('Escrever de outro jeito'), findsOneWidget);
  });

  testWidgets('o que ninguém conhece pode ser guardado só com o nome', (t) async {
    final api = ApiFalsa(p: respondido(), d: [{'data': diaTexto(), 'refeicoes': <dynamic>[]}])..casaTem = casaCheia();
    await abrirComida(t, api);
    await tocar(t, find.text('Registrar'));
    await tocar(t, find.text('Escrever'));
    await t.enterText(find.byType(TextField), 'xilofone');
    await tocar(t, find.text('Continuar'));
    await tocar(t, find.text('Guardar só com este nome'));
    await assentar(t);
    await tocar(t, find.text('Guardar'));
    final r = (((api.ultima('dia') as (String, Map)).$2)['refeicoes'] as List).single as Map;
    expect(r['t'], 'Xilofone');
  });
}
