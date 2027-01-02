import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:nosso_bolso_v3/core/plano/cartoes.dart';
import 'package:nosso_bolso_v3/core/plano/formas.dart';
import 'package:nosso_bolso_v3/core/plano/plano_mes.dart';
import 'package:nosso_bolso_v3/core/providers/cartoes_provider.dart';
import 'package:nosso_bolso_v3/core/providers/envelopes_provider.dart';
import 'package:nosso_bolso_v3/core/providers/mes_provider.dart';
import 'package:nosso_bolso_v3/core/providers/plano_provider.dart';
import 'package:nosso_bolso_v3/core/providers/transacoes_provider.dart';
import 'package:nosso_bolso_v3/core/providers/usuarios_provider.dart';
import 'package:nosso_bolso_v3/core/plano/receita_recebida.dart';
import 'package:nosso_bolso_v3/screens/extrato/edit_forma_cartao.dart';
import 'package:nosso_bolso_v3/screens/extrato/edit_transacao_sheet.dart';
import 'package:nosso_bolso_v3/screens/extrato/widgets/extrato_transacao_card.dart';
import 'package:nosso_bolso_v3/screens/lancar/despesa_passos.dart';
import 'package:nosso_bolso_v3/screens/lancar/sheet_compra.dart';
import 'package:nosso_bolso_v3/screens/lancar/sheet_receita.dart';
import 'package:nosso_bolso_v3/ui/theme/nb_theme.dart';
import 'apoio_fotos.dart';
import 'apoio_jejum.dart' show tocar;

// Valores inventados.
const _envs = [
  {'id': 'e1', 'nome_envelope': 'Lazer', 'emoji': '🎬', 'valor_planejado': 120.0},
  {'id': 'va', 'nome_envelope': 'Vale Alimentação', 'emoji': '🛒', 'valor_planejado': 0.0},
];

class _Perfil extends PerfilUsuarioNotifier {
  @override
  Future<Map<String, dynamic>?> build() async => {'id': 'u1', 'nome': 'Ana Souza', 'familia_id': 'f1'};
}

Future<List<Map<String, dynamic>>> _abrir(WidgetTester t, Widget tela, {double largura = 390, double altura = 900, double letra = 1}) async {
  final envios = <Map<String, dynamic>>[];
  t.view.physicalSize = Size(largura * 2, altura * 2);
  t.view.devicePixelRatio = 2;
  addTearDown(t.view.reset);
  final mes = diaIso(DateTime.now()).substring(0, 7);
  await t.pumpWidget(ProviderScope(
    overrides: [
      mesAtualProvider.overrideWith((ref) => mes),
      perfilUsuarioLogadoProvider.overrideWith(_Perfil.new),
      transacoesStreamProvider.overrideWith((ref) => Stream.value(const [])),
      envelopesViseisProvider.overrideWith((ref) => _envs),
      cartoesProvider.overrideWith((ref) async => const [Cartao.padrao]),
      faturaDoCartaoProvider.overrideWith((ref, a) => 0),
      enviarReceitaProvider.overrideWithValue((m, r, d) async => envios.add({...d, 'rota': r})),
      limiteMesProvider.overrideWith((ref) => AsyncValue.data(LimiteMes(mes: mes, receitas: const [], contasDoMes: const [], compromissos: const [], envelopes: _envs, compras: const []))),
    ],
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: nossoBolsoTheme(),
      builder: (c, f) => MediaQuery(data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(letra)), child: f!),
      home: Scaffold(body: Consumer(builder: (_, ref, __) {
        ref.watch(perfilUsuarioLogadoProvider);
        return tela;
      })),
    ),
  ));
  await t.pump();
  await t.pump();
  return envios;
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('pt_BR');
    await carregarLetras(); // larguras de verdade
  });

  test('Extrato separa dinheiro de Pix e o cálculo do mês conta os dois', () {
    String f(String? forma) => formaNoExtrato({'id': 't', 'forma_pagamento': forma, 'envelope_id': 'e1'}, const {}, const {'va'});
    expect([f('dinheiro'), f('pix'), f(null), f('va')], ['dinheiro', 'pix', 'pix', 'va']);
    final l = LimiteMes(mes: '2026-03', receitas: const [], contasDoMes: const [], compromissos: const [], envelopes: _envs,
        compras: comprasDoMes(const [{'tipo': 'despesa', 'valor': 2, 'envelope_id': 'e1', 'forma_pagamento': 'dinheiro'}], const [], const {'va'}));
    expect(l.disponivelDe(_envs.first), 118);
    expect(l.comprasNoCredito, 0); // não entra na fatura
  });

  test('Corrigir um lançamento para dinheiro manda só a forma', () {
    Map<String, dynamic> c(String? de, String para) =>
        camposFormaCartao(original: {'forma_pagamento': de}, forma: para, cartaoId: Cartao.padrao.id, cartoes: const [Cartao.padrao]);
    expect(c('pix', 'dinheiro'), {'forma_pagamento': 'dinheiro'});
    expect(c(null, 'pix'), isEmpty); // receita antiga, sem forma: nada muda
  });

  testWidgets('Uma pergunta por vez: Dinheiro é a última resposta', (t) async {
    await _abrir(t, const DespesaPassos(envelopeInicial: 'e1'), altura: 760);
    await tocar(t, find.text('2'));
    await tocar(t, find.text('Pronto'));
    expect(find.text(avisoDinheiro), findsOneWidget);
    await foto(t, '1-passos');
    await tocar(t, find.text('Dinheiro'));
    expect(find.text('Dinheiro'), findsOneWidget); // na tela de conferir
    expect(t.takeException(), isNull);
  });

  for (final (largura, letra) in [(390.0, 1.0), (320.0, 1.3)]) {
    testWidgets('Tudo em uma tela, $largura letra $letra: o saldo da conta não muda', (t) async {
      await _abrir(t, const SheetCompra(envelopeInicial: 'e1'), largura: largura, letra: letra, altura: 1000);
      await t.enterText(find.byType(TextField).first, '2,00');
      await t.tap(find.text('Dinheiro'));
      await t.pumpAndSettle();
      expect(find.text(avisoDinheiro), findsOneWidget);
      expect(find.text('não muda'), findsOneWidget);
      await foto(t, '2-compra-${largura.round()}');
      await t.tap(find.text('Pix/Débito'));
      await t.pumpAndSettle();
      expect(find.text('não muda'), findsNothing);
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('Receita: começa em Na conta e não manda a forma', (t) async {
    final envios = await _abrir(t, const SheetReceita());
    await t.enterText(find.byType(TextField).first, '30,00');
    await t.pumpAndSettle();
    await t.tap(find.text('Lançar receita'));
    await t.pump();
    expect(envios.last['rota'], '/transacoes/receita');
    expect(envios.last.containsKey('forma_pagamento'), isFalse);
    await t.pumpAndSettle(const Duration(seconds: 1));
  });

  testWidgets('Receita em dinheiro leva a forma ao servidor; na reserva não pergunta', (t) async {
    final envios = await _abrir(t, const SheetReceita());
    await t.enterText(find.byType(TextField).first, '30,00');
    await t.tap(find.text('Em dinheiro'));
    await t.pumpAndSettle();
    await foto(t, '3-receita');
    await t.tap(find.text('Guardar na reserva'));
    await t.pumpAndSettle();
    expect(find.text('COMO VOCÊ RECEBEU?'), findsNothing);
    await t.tap(find.text('Orçamento do mês'));
    await t.pumpAndSettle();
    await t.tap(find.text('Lançar receita'));
    await t.pump();
    expect(envios.last['forma_pagamento'], 'dinheiro');
    await t.pumpAndSettle(const Duration(seconds: 1));
  });

  testWidgets('Editar receita também deixa trocar para dinheiro', (t) async {
    await _abrir(t, const EditTransacaoSheet(transacao: {'id': 't1', 'tipo': 'receita', 'valor': 50.0, 'data': '2026-03-10', 'descricao': 'Venda'}));
    await t.tap(find.text('Em dinheiro'));
    await t.pumpAndSettle();
    expect(find.text(avisoDinheiro), findsOneWidget);
    await foto(t, '4-editar');
    expect(t.takeException(), isNull);
  });

  testWidgets('O selo Dinheiro cabe na linha do Extrato', (t) async {
    await _abrir(t, const Column(children: [
      ExtratoTransacaoCard(transacao: {'id': 'a', 'tipo': 'despesa', 'valor': 2.0, 'descricao': 'Sorvete', 'forma_pagamento': 'dinheiro', 'envelopes': {'nome_envelope': 'Manutenção do apartamento'}, 'usuarios': {'nome': 'Ana'}}),
      ExtratoTransacaoCard(transacao: {'id': 'b', 'tipo': 'receita', 'valor': 30.0, 'descricao': 'Venda de bolo', 'forma_pagamento': 'dinheiro', 'usuarios': {'nome': 'Ana'}}),
    ]), largura: 320, altura: 300);
    expect(find.text('DINHEIRO'), findsNWidgets(2));
    await foto(t, '5-extrato');
    expect(t.takeException(), isNull);
  });
}
