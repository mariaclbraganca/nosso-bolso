import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/core/plano/grupos_categorias.dart';
import 'package:nosso_bolso_v3/core/providers/mes_provider.dart';
import 'package:nosso_bolso_v3/core/providers/plano_provider.dart';
import 'package:nosso_bolso_v3/core/providers/transacoes_provider.dart';
import 'package:nosso_bolso_v3/screens/home/widgets/home_categorias.dart';
import 'package:nosso_bolso_v3/ui/theme/nb_theme.dart';
import 'apoio_fotos.dart';

Map<String, dynamic> cat(String nome, [double v = 0, Map<String, dynamic> mais = const {}]) =>
    {'id': nome, 'nome_envelope': nome, 'valor_planejado': v, 'natureza': 'consumo', 'emoji': '📦', ...mais};

final cats = [
  cat('Viagem'), cat('Presente'), cat('Lazer', 140), cat('Reforma', 1250, {'temporaria_mes': '2027-01'}), cat('Empresa'),
  cat('Manutenção do apartamento', 1200), cat('Combustível', 310), cat('Vestuário'), cat('Farmácia', 210), //
];
const gastos = {'Manutenção do apartamento': 460.0, 'Combustível': 280.0, 'Lazer': 162.0, 'Presente': 50.0, 'Vestuário': 80.0};

Future<void> abrir(WidgetTester t, {Map<String, double> g = gastos, double letra = 1, double largura = 390}) async {
  t.view.devicePixelRatio = 2;
  t.view.physicalSize = Size(largura * 2, 1100 * 2);
  addTearDown(t.view.reset);
  await t.pumpWidget(ProviderScope(
    overrides: [
      mesAtualProvider.overrideWith((ref) => '2027-01'),
      gastosPorEnvelopeNoMesProvider.overrideWithValue(g),
      limiteMesProvider.overrideWithValue(const AsyncValue.loading()),
    ],
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: nossoBolsoTheme(),
      builder: (c, w) => MediaQuery(data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(letra)), child: w!),
      home: Scaffold(body: SingleChildScrollView(padding: const EdgeInsets.all(16), child: HomeCategorias(envelopes: cats))),
    ),
  ));
  await t.pump();
}

void main() {
  setUpAll(() async {
    if (pastaFotos.isNotEmpty) await carregarLetras();
  });

  List<String> nomes(List<Map<String, dynamic>> l) => [for (final e in l) e['nome_envelope'] as String];

  test('Separa o plano, o gasto fora dele e o que não teve nada', () {
    final g = GruposCategorias(cats, gastos);
    expect(nomes(g.noPlano), ['Reforma', 'Manutenção do apartamento', 'Combustível', 'Farmácia', 'Lazer']);
    expect(nomes(g.foraDoPlano), ['Vestuário', 'Presente']); // maior gasto primeiro
    expect(g.totalFora, 130);
    expect(nomes(g.outras), ['Empresa', 'Viagem']);
  });

  test('Estimativa e dinheiro guardado contam como plano', () {
    final g = GruposCategorias([
      cat('Curso', 0, {'estimativa_mes': 90}),
      cat('Reserva', 0, {'natureza': 'reserva', 'saldo_atual': 800}),
      cat('Reserva vazia', 0, {'is_reserva': true}),
    ], const {});
    expect(nomes(g.noPlano), ['Curso', 'Reserva']);
    expect(nomes(g.outras), ['Reserva vazia']);
  });

  test('O anel: resta, atenção, passou e guardado', () {
    AnelCategoria a(double v, double gasto, [Map<String, dynamic> m = const {}]) => AnelCategoria(cat('x', v, m), gasto);
    expect((a(1200, 460).valor, a(1200, 460).tom), (740, TomAnel.normal));
    expect((a(310, 280).valor, a(310, 280).tom), (30, TomAnel.atencao));
    expect((a(140, 162).valor, a(140, 162).tom, a(140, 162).fracao), (22, TomAnel.passou, 1));
    expect((a(150, 150).valor, a(150, 150).tom), (0, TomAnel.atencao)); // gastou tudo, não passou
    expect((a(0, 30, {'estimativa_mes': 90}).valor, a(0, 30, {'estimativa_mes': 90}).legenda), (60, 'restam, estimativa'));
    expect((a(-50, 20).valor, a(-50, 20).tom), (70, TomAnel.passou)); // vale que já começou o mês devendo
    final r = a(0, 0, {'natureza': 'objetivo', 'saldo_atual': 250, 'valor_objetivo': 1000});
    expect((r.valor, r.fracao, r.tom), (250, 0.25, TomAnel.guardado));
  });

  testWidgets('Mostra os grupos e abre as outras num toque', (t) async {
    await abrir(t);
    expect(find.text('No plano de janeiro'), findsOneWidget);
    expect(find.text('Reforma'), findsOneWidget);
    expect(find.text('Gasto sem valor separado: R\$ 130,00.'.replaceAll(' 130', '\u00a0130')), findsOneWidget);
    expect(find.text('Viagem'), findsNothing);
    await foto(t, 'aneis');
    await t.tap(find.textContaining('Ver as outras 2 categorias'));
    await t.pump();
    expect(find.text('Viagem'), findsOneWidget);
    await foto(t, 'aneis-todas');
    await t.tap(find.textContaining('Esconder'));
    await t.pump();
    expect(find.text('Viagem'), findsNothing);
  });

  testWidgets('Sem gasto fora do plano, essa parte não aparece', (t) async {
    await abrir(t, g: const {});
    expect(find.text('Fora do plano'), findsNothing);
    expect(find.textContaining('Ver as outras 4 categorias'), findsOneWidget);
  });

  for (final (letra, largura) in [(2.0, 320.0), (1.3, 320.0), (1.0, 320.0), (1.0, 360.0), (1.0, 800.0)]) {
    testWidgets('Cabe com letra $letra em $largura', (t) async {
      await abrir(t, letra: letra, largura: largura);
      expect(t.takeException(), isNull);
      await foto(t, 'aneis-$letra-${largura.toInt()}');
    });
  }
}
