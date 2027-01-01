import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:nosso_bolso_v3/core/plano/cartoes.dart';
import 'package:nosso_bolso_v3/core/plano/resumo_mes.dart';
import 'package:nosso_bolso_v3/core/providers/cartoes_provider.dart';
import 'package:nosso_bolso_v3/core/providers/contas_bancarias_provider.dart';
import 'package:nosso_bolso_v3/core/providers/envelopes_provider.dart';
import 'package:nosso_bolso_v3/core/providers/mes_provider.dart';
import 'package:nosso_bolso_v3/core/providers/resumo_mes_provider.dart';
import 'package:nosso_bolso_v3/core/providers/transacoes_provider.dart';
import 'package:nosso_bolso_v3/core/providers/usuarios_provider.dart';
import 'package:nosso_bolso_v3/screens/extrato/extrato_screen.dart';
import 'package:nosso_bolso_v3/ui/theme/nb_theme.dart';
import 'apoio_fotos.dart';

class _Perfil extends PerfilUsuarioNotifier {
  @override
  Future<Map<String, dynamic>?> build() async => {'id': 'u1', 'nome': 'Ana', 'familia_id': 'f1', 'role': 'admin'};
}

Map<String, dynamic> _conta(String u, String nome, double saldo) => {'id': u, 'nome': nome, 'saldo_conta': saldo};
final _duas = [_conta('u1', 'Ana Souza', 1200.5), _conta('u2', 'Bia', 800.25)];
Map<String, dynamic> _t(String id, String quem, String nome, double v) =>
    {'id': id, 'tipo': 'despesa', 'valor': v, 'data': '2026-03-10', 'usuario_id': quem, 'envelope_id': 'm', 'descricao': nome, 'forma_pagamento': 'pix'};

Future<void> _abrir(WidgetTester t, {double total = 2000.75, Future<List<Map<String, dynamic>>> Function()? contas, double largura = 390, double letra = 1, bool lista = true}) async {
  await t.runAsync(carregarLetras);
  t.view.physicalSize = Size(largura * 2, 1688);
  t.view.devicePixelRatio = 2;
  addTearDown(t.view.reset);
  await t.pumpWidget(ProviderScope(
    overrides: [
      perfilUsuarioLogadoProvider.overrideWith(_Perfil.new),
      listaUsuariosProvider.overrideWith((ref) => Stream.value(const [{'id': 'u1', 'nome': 'Ana'}, {'id': 'u2', 'nome': 'Bia'}])),
      mesAtualProvider.overrideWith((ref) => '2026-03'),
      envelopesProvider.overrideWith((ref) => Stream.value(const [{'id': 'm', 'nome_envelope': 'Mercado', 'valor_planejado': 500, 'saldo_atual': 0}])),
      envelopesViseisProvider.overrideWithValue(const []),
      cartoesProvider.overrideWith((ref) async => const [Cartao.padrao]),
      cartaoPorTransacaoProvider.overrideWithValue(const {}),
      saldoGeralProvider.overrideWith((ref) => Stream.value(total)),
      contasBancariasProvider.overrideWith((ref) => contas == null ? _duas : contas()),
      resumoMesProvider.overrideWith((ref) => const ResumoMes(ganho: 5400, compras: 2100.4, contasPagas: 1300)),
      transacoesStreamProvider.overrideWith((ref) => Stream.value([if (lista) ...[_t('1', 'u1', 'Padaria', 12), _t('2', 'u2', 'Feira', 30)]])),
    ],
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: nossoBolsoTheme(),
      builder: (c, f) => MediaQuery(data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(letra)), child: f!),
      home: const ExtratoScreen(naBarra: true),
    ),
  ));
  for (var i = 0; i < 4; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));

  testWidgets('Mostra o total, cada conta e a explicação curta', (t) async {
    await _abrir(t);
    for (final v in [2000.75, 1200.5, 800.25, 5400, 3400.4, 1999.6]) {
      expect(find.text(brl(v)), findsOneWidget, reason: '$v');
    }
    expect(find.text('Ganho menos gasto, já com as compras no crédito.'), findsOneWidget);
    expect(find.text('Sem conta definida'), findsNothing);
    expect(t.takeException(), isNull);
    await foto(t, '4-tela-pronta');
  });

  testWidgets('Tocar na conta mostra só aquela pessoa; tocar de novo, todos', (t) async {
    await _abrir(t);
    expect(find.text('Padaria'), findsOneWidget);
    await t.tap(find.text('Conta Bia'));
    await t.pump();
    expect([find.text('Padaria').evaluate().length, find.text('Feira').evaluate().length], [0, 1]);
    await foto(t, '5-conta-tocada');
    await t.tap(find.text('Conta Bia'));
    await t.pump();
    expect(find.text('Padaria'), findsOneWidget);
  });

  testWidgets('Diferença sem dono aparece, em vez de a soma não bater', (t) async {
    await _abrir(t, total: 2010.75);
    expect(find.text('Sem conta definida'), findsOneWidget);
    expect(find.text(brl(10)), findsOneWidget);
  });

  testWidgets('Sem contas cadastradas ou com erro, fica só o total', (t) async {
    for (final c in [() async => <Map<String, dynamic>>[], () async => throw 'sem o campo']) {
      await t.pumpWidget(const SizedBox());
      await _abrir(t, contas: c);
      expect(find.text(brl(2000.75)), findsOneWidget);
      expect(find.textContaining('onta '), findsNothing);
      expect(t.takeException(), isNull);
    }
  });

  testWidgets('Cabe em tela pequena com letra grande', (t) async {
    await _abrir(t, largura: 320, letra: 1.3, lista: false);
    expect(t.takeException(), isNull);
  });
}
