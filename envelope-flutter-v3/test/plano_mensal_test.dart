import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/core/plano/categorias_plano.dart';
import 'package:nosso_bolso_v3/core/plano/plano_mensal.dart';
import 'package:nosso_bolso_v3/core/plano/sugestao_orcamento.dart';
import 'package:nosso_bolso_v3/core/providers/fixos_provider.dart';
import 'package:nosso_bolso_v3/core/providers/plano_mensal_provider.dart';
import 'package:nosso_bolso_v3/screens/planejar/planejar_tab.dart';
import 'package:nosso_bolso_v3/ui/theme/nb_theme.dart';

Map<String, dynamic> env(String id, String nome, [double v = 0, String? temp]) =>
    {'id': id, 'nome_envelope': nome, 'valor_planejado': v, 'temporaria_mes': temp};

const resumos = [
  ResumoCategoria(id: 'm', nome: 'Mercado', orcado: 1300, meses: [1500, 1500, 1503], gastoMesAtual: 0),
  ResumoCategoria(id: 'l', nome: 'Lazer', orcado: 300, meses: [0, 0, 0], gastoMesAtual: 0),
];

List<CategoriaPlano> cats({Map<String, double> definidos = const {}, bool rascunho = true, BaseRascunho base = BaseRascunho.astrix, Map<String, double> gastos = const {}}) =>
    categoriasDoPlano(
      envelopes: [env('m', 'Mercado', 1300), env('l', 'Lazer', 300), env('t', 'Curso', 90, '2027-01')],
      definidos: definidos,
      anteriores: const {'m': 1111, 'l': 222},
      gastos: gastos,
      resumos: resumos,
      sugestoes: const [(id: 'm', valor: 1200, motivo: 'Vem caindo.')],
      rascunho: rascunho,
      base: base,
    );

PlanoMensal plano({bool rascunho = true, List<CategoriaPlano>? categorias, List<Map<String, dynamic>> pendentes = const []}) {
  final r = receitasDoPlano(const [
    {'id': 'a', 'nome': 'Salário', 'tipo': 'dinheiro', 'valor': 500, 'quem': 'Bia'},
    {'id': 'b', 'nome': 'Freela', 'tipo': 'eventual', 'valor': 900, 'quem': 'Caio'},
    {'id': 'v', 'nome': 'Vale', 'tipo': 'vale', 'valor': 750},
    {'id': 's2', 'nome': 'Salário Ana', 'tipo': 'dinheiro', 'valor': 5000, 'dia': 30, 'quem': 'Ana'},
  ], const [
    {'id': 's1', 'nome': 'Salário Ana', 'tipo': 'dinheiro', 'valor': 5000, 'dia': 30, 'quem': 'Ana'},
    {'id': 'x', 'nome': 'Outra', 'tipo': 'dinheiro', 'valor': 10, 'dia': 5},
  ]);
  return PlanoMensal(
    mes: '2027-01',
    rascunho: rascunho,
    categorias: categorias ?? cats(rascunho: rascunho),
    receitas: r.certas,
    incertas: r.incertas,
    contas: contasDoPlano(const [
      {'id': 'f1', 'nome': 'Energia', 'mes': '2027-01', 'valor': 610.35, 'dia_vencimento': 10, 'pago': false},
      {'id': 'f2', 'nome': 'Internet', 'mes': '2027-01', 'valor': 100, 'dia_vencimento': 1, 'pago': true},
      {'id': 'f3', 'nome': 'Cartão Bia', 'mes': '2027-01', 'valor': 315, 'dia_vencimento': 14, 'pago': false},
    ], const [], const {
      'f1': {'planejado': 480.20, 'boleto': {'valor': 610.35, 'vencimento': '2027-01-10', 'quem': 'Ana'}},
      'f2': {'pago': {'dia': '2027-01-02', 'quem': 'Bia'}},
    }),
    faturas: const [(nome: 'Fatura Ana', dia: 7, total: 3000, parcelas: 1000, paga: false)],
    parcelas: 1000,
    reservas: const [],
    pendentes: pendentes,
  );
}

void main() {
  test('Salário do fim do mês paga o mês seguinte; incerta não conta', () {
    final p = plano();
    expect(p.receitas.map((r) => r['id']), ['s1', 'a']);
    expect(p.incertas.map((r) => r['id']), ['b', 'v']);
    expect(p.entra, 5500);
    expect(p.porPessoa, {'Ana': 5000, 'Bia': 500});
  });

  test('Fatura não é somada: só parcelas; conta paga continua no total', () {
    final p = plano();
    expect(p.contas.map((c) => c['nome']), ['Internet', 'Energia']);
    expect(p.contas.first['pago'], true); // o detalhe não cobre o campo pago
    expect(p.totalContas, closeTo(710.35, 0.001));
    expect(p.pagoContas, 100);
    expect(p.sai, closeTo(710.35 + 1000 + 1200 + 90, 0.001));
  });

  test('O que a pessoa definiu não muda quando troca a base do rascunho', () {
    double v(List<CategoriaPlano> l, String id) => l.firstWhere((c) => c.id == id).valor;
    for (final (b, m) in [(BaseRascunho.astrix, 1200.0), (BaseRascunho.media, 1510.0), (BaseRascunho.anterior, 1111.0), (BaseRascunho.branco, 0.0)]) {
      expect(v(cats(base: b), 'm'), m, reason: b.rotulo);
      expect(v(cats(base: b, definidos: {'m': 777}), 'm'), 777);
      expect(v(cats(base: b), 't'), 90); // temporária já nasce com valor
    }
    expect(v(cats(rascunho: false), 'm'), 1300); // mês aberto herda o da categoria
  });

  test('Mês em andamento: gasto sem orçado aparece e pesa no resultado', () {
    final p = plano(rascunho: false, categorias: cats(rascunho: false, definidos: {'l': 0}, gastos: {'l': 400, 'm': 1400}));
    expect(p.categorias.map((c) => c.id), ['m', 't', 'l']);
    expect(p.alemDoOrcado, 500); // 100 do mercado + 400 do lazer
    expect(p.resultado, closeTo(5500 - 710.35 - 1000 - 1390 - 500, 0.001));
  });

  test('Conta de consumo diz de onde veio o valor', () {
    Map<String, dynamic> f(String mes, double v) => {'nome': 'Água', 'mes': mes, 'valor': v};
    final antes = [f('2026-10', 10), f('2026-11', 20), f('2026-12', 30)];
    expect(comoFoiEstimada(f('2027-01', 20), antes), 'média das últimas contas');
    expect(comoFoiEstimada(f('2027-01', 30), antes), 'valor da última conta');
    expect(comoFoiEstimada(f('2027-01', 55), antes), isNull);
    expect(comoFoiEstimada({...f('2027-01', 20), 'pago': true}, antes), isNull);
  });

  Future<void> abrir(WidgetTester t, PlanoMensal p, {double largura = 375}) async {
    t.view.physicalSize = Size(largura, 6000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(ProviderScope(
      overrides: [
        fixosStreamProvider.overrideWith((ref) => Stream.value(const [])),
        sugestaoCarregadaProvider.overrideWith((ref, mes) => (itens: const <SugestaoCategoria>[], comentario: null, porIa: true)),
      ],
      child: MaterialApp(theme: nossoBolsoTheme(), home: Scaffold(body: ListaDoPlano(plano: p))),
    ));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  }

  testWidgets('Rascunho mostra a falta, o boleto ao lado do planejado e o aviso pendente', (t) async {
    await abrir(t, plano(
      categorias: cats(definidos: {'m': 9000}),
      pendentes: const [
        {'id': 'p', 'tipo': 'novo', 'emissor': 'EMPRESA EXEMPLO LTDA', 'valor': 250, 'dia': '2026-12-24', 'quem': 'Ana', 'motivo': 'desconhecido'},
      ],
    ));
    expect(find.text('Falta para fechar janeiro'), findsOneWidget);
    expect(find.text('Rascunho do Astrix'), findsOneWidget);
    expect(find.text('Boleto para confirmar'), findsOneWidget);
    expect(find.text('Planejado ${brl(480.20)} · boleto ${brl(610.35)}'), findsOneWidget);
    expect(find.text('✓ Pago em 02/01 por Bia'), findsOneWidget);
    expect(find.text('Voltar para a sugestão (${brl(1200)})'), findsOneWidget);
    expect(find.text('Só entram quando caírem na conta'), findsOneWidget);
    expect(find.text('É renda certa'), findsOneWidget); // o vale não tem o botão
  });

  testWidgets('Mês aberto cabe em tela estreita e a conta paga não se edita', (t) async {
    await abrir(t, plano(rascunho: false, categorias: cats(rascunho: false, gastos: {'m': 1400})), largura: 320);
    expect(find.text('Ainda pode distribuir'), findsOneWidget);
    expect(find.text('Gasto ${brl(1400)} · passou ${brl(100)}'), findsOneWidget);
    expect(find.byTooltip('Tirar Internet'), findsNothing);
    expect(find.byTooltip('Tirar Energia'), findsOneWidget);
    expect(find.text('Usar também em fevereiro'), findsOneWidget);
  });
}
