import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/core/cuidar/horarios.dart';
import 'package:nosso_bolso_v3/core/providers/compras_gastos_provider.dart';
import 'package:nosso_bolso_v3/core/providers/economia_provider.dart';
import 'package:nosso_bolso_v3/core/providers/transacoes_provider.dart';
import 'package:nosso_bolso_v3/core/services/economia_api.dart';
import 'package:nosso_bolso_v3/screens/compras/despensa_screen.dart';
import 'package:nosso_bolso_v3/screens/compras_gastos/acaba_tela.dart';
import 'package:nosso_bolso_v3/screens/compras_gastos/compras_gastos_tela.dart';
import 'package:nosso_bolso_v3/screens/compras_gastos/eventual_tela.dart';
import 'package:nosso_bolso_v3/screens/compras_gastos/incluir_produto.dart';
import 'package:nosso_bolso_v3/screens/compras_gastos/repete_tela.dart';
import 'package:nosso_bolso_v3/screens/meta_gasto/meta_escolher.dart';
import 'package:nosso_bolso_v3/ui/theme/nb_theme.dart' show brl;
import 'apoio_fotos.dart';
import 'apoio_treino.dart';

final _h = DateTime(2030, 5, 20);
String _d(int atras) => chaveDia(DateTime.now().subtract(Duration(days: atras)));

Map<String, dynamic> _p(String k, String nome, List<(String, num?, double)> c, {String base = 'un', String um = 'rolo', Map<String, dynamic> marca = const {}}) =>
    {'chave': k, 'nome': nome, 'base': base, 'um': um, 'marca': marca, 'compras': [for (final (em, q, v) in c) {'em': em, 'quanto': q, 'valor': v}]};

class _Api extends EconomiaApi {
  _Api(this.tem);
  List<Map<String, dynamic>> tem;
  bool cai = false;
  final mandou = <(String, Map<String, dynamic>)>[];
  @override
  Future<List> reposicao() async => cai ? throw Exception('sem internet') : tem;
  @override
  Future<void> marcarProduto(String k, Map<String, dynamic> m) async {
    if (cai) throw Exception('sem internet');
    mandou.add((k, m));
    tem = [for (final p in tem) p['chave'] == k ? {...p, 'marca': m} : p, if (tem.every((p) => p['chave'] != k)) _p(k, '${m['nome']}', const [], marca: m)];
  }

  @override
  Future<MetaGasto?> meta(String mes) async => null;
}

List<Map<String, dynamic>> get _prateleira => [
      _p('racao', 'Ração', [(_d(57), 15000, 140), (_d(27), 15000, 150)], base: 'g'),
      _p('papel-higienico', 'Papel higiênico', [(_d(60), 12, 18), (_d(20), 24, 36)]),
      _p('shampoo', 'Shampoo', [(_d(2), 400, 32)], base: 'ml'),
      _p('sabao-em-barra', 'Sabão em barra', [(_d(150), 800, 6)], base: 'g'),
    ];

List<Map<String, dynamic>> get _lanc {
  final h = DateTime.now();
  return [
    for (var m = 1; m <= 3; m++)
      for (var i = 0; i < 12; i++)
        {'id': 'a$m$i', 'tipo': 'despesa', 'valor': i < 8 ? 30 : 12 + i, 'descricao': i < 8 ? 'Lanche da esquina' : 'Loja $m$i', 'envelope_id': 'lanche', 'data': chaveDia(DateTime(h.year, h.month - m, 2 + i * 2))},
    {'id': 'p', 'tipo': 'despesa', 'valor': 760, 'descricao': 'Pneus', 'envelope_id': null, 'data': chaveDia(DateTime(h.year, h.month - 1, 5))},
    {'id': 'g', 'tipo': 'despesa', 'valor': 350, 'descricao': 'Conserto da geladeira', 'envelope_id': null, 'data': chaveDia(DateTime(h.year, h.month - 2, 5))},
    {'id': 'm', 'tipo': 'despesa', 'valor': 900, 'descricao': 'Móvel', 'envelope_id': 'casa', 'data': chaveDia(DateTime(h.year, h.month - 2, 6))},
  ];
}

GastoDoMes _g(String id, double limite) => (id: id, nome: 'Lanches', emoji: '', limite: limite, gasto: 0, env: {'id': id});

Future<ProviderContainer> _tela(WidgetTester t, _Api a, Widget tela, {double largura = 390, double texto = 1, ApiFalsa? casa}) => abrirJejum(t, casa ?? ApiFalsa(), tela: tela, largura: largura, texto: texto, mais: [
      economiaApiProvider.overrideWithValue(a),
      transacoesStreamProvider.overrideWith((_) => Stream.value(_lanc)),
      gastosDoMesProvider.overrideWith((_, __) => [_g('lanche', 300), _g('casa', 1000)]),
    ]);

void main() {
  test('dura pela quantidade; o que a pessoa disse vale até a compra seguinte', () {
    final p = Produto(_p('x', 'X', [('2030-03-01', 12, 18), ('2030-05-01', 24, 36)]));
    expect([p.dura, p.restam(_h), p.quantia], [122, 103, '24 rolos']);
    expect(p.acabou(_h).marca, {'dura': 19, 'lista': true, 'em': '2030-05-20'});
    expect(p.acabou(_h).restam(_h), 0);
    expect(p.aindaTem(_h).dura, 129);
    expect(p.acabou(_h).aindaTem(_h).restam(_h), 7);
    final depois = Produto({...p.acabou(_h).json, 'compras': [...p.json['compras'] as List, {'em': '2030-05-22', 'quanto': 24, 'valor': 36.0}]});
    expect([depois.naLista, depois.dito], [false, null]);
    expect(depois.lista(true, DateTime(2030, 5, 25)).dito, null); // o antigo não volta a valer
  });

  test('comprei sem cupom ensina; cupom do mesmo dia não conta em dobro', () {
    final p = Produto(_p('x', 'X', [('2030-05-01', 12, 18)]));
    expect([p.dura, p.perguntar(_h), p.semNoticia(_h)], [null, true, true]);
    expect(p.respondeu(0, _h).perguntar(_h), false);
    expect(p.respondeu(30, _h).restam(_h), 11);
    final c = p.respondeu(30, _h).comprei(DateTime(2030, 5, 21));
    expect([c.dura, c.compras.length, c.quantia], [20, 2, '']);
    expect(Produto({...c.json, 'compras': [...p.json['compras'] as List, {'em': '2030-05-20', 'quanto': 24, 'valor': 1.0}]}).compras.length, 2);
    final semTamanho = Produto(_p('x', 'X', [('2030-04-01', null, 18), ('2030-05-01', 12, 18)]));
    expect(semTamanho.dura, 30);
    expect(chaveDoProduto(' Vela de São João! '), 'vela-de-sao-joao');
    final n = Produto.novo('vela', 'Vela', 30, _h);
    expect([n.restam(_h), n.quantia, n.naLista], [30, '', false]);
  });

  testWidgets('acaba: ordem, já acabou põe na lista e desfazer devolve', (t) async {
    final a = _Api(_prateleira);
    await _tela(t, a, const AcabaTela());
    expect(find.textContaining('Ração acaba em uns 3 dias'), findsOneWidget);
    await tocar(t, find.text('Já acabou').first);
    expect([a.mandou.last.$1, a.mandou.last.$2], ['racao', {'dura': 27, 'lista': true, 'em': _d(0)}]);
    expect(find.textContaining('Aprendi: dura 27 dias'), findsOneWidget);
    await tocar(t, find.text('Desfazer'));
    expect([a.mandou.last.$1, a.mandou.last.$2], ['racao', <String, dynamic>{}]);
    await tocar(t, find.text('1 mês'));
    expect(a.mandou.last.$1, 'shampoo');
    expect(find.text('Quanto tempo dura na sua casa?'), findsNothing);
    await tocar(t, find.widgetWithText(TextButton, 'Comprei'));
    expect(a.mandou.last.$2['compras'], [_d(0)]);
    await tocar(t, find.text('Não acompanhar este produto').first);
    expect([a.mandou.last.$1, a.mandou.last.$2], ['racao', {'fora': true, 'em': _d(0)}]);
    expect(find.text('Ração'), findsNothing);
    await fechar(t);
  });

  testWidgets('sem internet: volta como estava e avisa; na abertura oferece tentar', (t) async {
    final a = _Api(_prateleira);
    await _tela(t, a, const AcabaTela());
    a.cai = true;
    await tocar(t, find.text('Pôr na lista').first);
    expect(find.textContaining('Não consegui salvar'), findsOneWidget);
    expect(find.text('Está na lista'), findsNothing);
    await fechar(t);
    await _tela(t, _Api(const [])..cai = true, const AcabaTela());
    expect(find.text('Tentar de novo'), findsOneWidget);
    await fechar(t);
  });

  testWidgets('incluir: um que já existe na lista de comuns e um escrito', (t) async {
    final a = _Api([]);
    await _tela(t, a, const AcabaTela());
    await tocar(t, find.text('Incluir um produto'));
    await tocar(t, find.text('Escrever outro'));
    await t.enterText(find.byType(TextField), 'Vela');
    await tocar(t, find.text('Continuar'));
    await tocar(t, find.text('2 meses'));
    expect([a.mandou.single.$1, a.mandou.single.$2], ['vela', {'nome': 'Vela', 'dura': 60, 'em': _d(0), 'compras': [_d(0)]}]);
    expect(find.text('Vela'), findsOneWidget);
    await fechar(t);
  });

  testWidgets('lista do mercado junta comida e o resto', (t) async {
    final a = _Api([_p('esponja', 'Esponja', [(_d(9), 1, 5)], marca: {'lista': true, 'em': _d(1)})]);
    await _tela(t, a, const Scaffold(body: FaltaEmCasa()));
    expect(find.text('Esponja'), findsOneWidget);
    await tocar(t, find.text('Comprei'));
    expect(a.mandou.single.$2['compras'], [_d(0)]);
    expect(find.text('Esponja'), findsNothing);
    await fechar(t);
  });

  testWidgets('repete: a conta muda na hora e leva para a meta, sem guardar nada sozinha', (t) async {
    final a = _Api([]);
    await _tela(t, a, const RepeteTela());
    expect(find.text('Lanche da esquina'), findsOneWidget);
    await tocar(t, find.text('Levar para a meta do mês'));
    expect(find.textContaining('Primeiro diminua'), findsOneWidget);
    for (var i = 0; i < 3; i++) {
      await tocar(t, find.byTooltip('Lanche da esquina: uma vez a menos'));
    }
    expect(find.textContaining('a menos por mês'), findsOneWidget);
    await t.pump(const Duration(seconds: 7));
    await assentar(t);
    await tocar(t, find.text('Levar para a meta do mês'));
    expect(find.byType(ValorDaMetaTela), findsOneWidget);
    expect(a.mandou, isEmpty);
    await fechar(t);
  });

  testWidgets('de vez em quando: o que já tem categoria com limite não entra na soma', (t) async {
    await _tela(t, _Api([]), const EventualTela());
    expect(find.text('Pneus'), findsOneWidget);
    expect(find.text('Móvel'), findsNothing);
    expect(find.textContaining('somou ${brl(1110)}'), findsOneWidget);
    expect(find.text('Separar ${brl(370)} por mês'), findsOneWidget);
    await tocar(t, find.text('Não contar').first);
    expect(find.textContaining('somou ${brl(350)}'), findsOneWidget);
    await fechar(t);
  });

  for (final (l, x, n) in const [(390.0, 1.0, 'n'), (320.0, 1.6, 'g')]) {
    testWidgets('cabe em $l', (t) async {
      if (pastaFotos.isNotEmpty) await t.runAsync(carregarLetras);
      for (final (nome, tela) in const [('0', ComprasGastosTela()), ('1acaba', AcabaTela()), ('2incluir', IncluirProdutoTela()), ('3repete', RepeteTela()), ('4eventual', EventualTela())]) {
        await _tela(t, _Api(_prateleira), tela, largura: l, texto: x);
        if (pastaFotos.isNotEmpty) t.view.physicalSize = Size(l, x > 1 ? 3400 : 1700);
        await assentar(t);
        expect(t.takeException(), isNull, reason: nome);
        await foto(t, 'cg_${n}_$nome');
        await t.pumpWidget(const SizedBox());
      }
    });
  }
}
