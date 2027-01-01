import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show EmptyLocalStorage, FlutterAuthClientOptions, Supabase;
import 'package:nosso_bolso_v3/core/plano/compra_parecida.dart';
import 'package:nosso_bolso_v3/core/plano/plano_mes.dart';
import 'package:nosso_bolso_v3/core/providers/envelopes_provider.dart';
import 'package:nosso_bolso_v3/core/providers/plano_provider.dart';
import 'package:nosso_bolso_v3/core/providers/cartoes_provider.dart';
import 'package:nosso_bolso_v3/core/plano/cartoes.dart';
import 'package:nosso_bolso_v3/core/providers/transacoes_provider.dart';
import 'package:nosso_bolso_v3/core/providers/usuarios_provider.dart';
import 'package:nosso_bolso_v3/screens/lancar/despesa_passos.dart';
import 'package:nosso_bolso_v3/screens/lancar/mesma_compra.dart';
import 'package:nosso_bolso_v3/screens/lancar/sheet_compra.dart';
import 'package:nosso_bolso_v3/ui/theme/nb_theme.dart';
import 'apoio_comida.dart';
import 'apoio_fotos.dart';

Map<String, dynamic> _t(double v, String dia, {String? nome, String tipo = 'despesa', String quem = 'u2', Map<String, dynamic> mais = const {}}) =>
    {'id': 't$v$dia', 'valor': v, 'data': dia, 'tipo': tipo, 'descricao': nome, 'usuario_id': quem, 'envelope_id': 'm', ...mais};

class _Perfil extends PerfilUsuarioNotifier {
  @override
  Future<Map<String, dynamic>?> build() async => {'id': 'u1', 'nome': 'Ana', 'familia_id': 'f1'};
}

/// Abre a confirmação de um aviso por cima de uma tela, como no app.
Future<List<String>> _abrir(WidgetTester t, Map<String, dynamic> lancada, Map<String, dynamic> aviso, {double letra = 1, double largura = 390}) async {
  final ligados = <String>[];
  t.view.physicalSize = Size(largura * 2, 1688);
  t.view.devicePixelRatio = 2;
  addTearDown(t.view.reset);
  await t.runAsync(carregarLetras);
  await t.pumpWidget(ProviderScope(
    overrides: [
      envelopesViseisProvider.overrideWithValue([{'id': 'm', 'nome_envelope': 'Mercado', 'valor_planejado': 500}]),
      envelopesProvider.overrideWith((ref) => Stream.value(const [{'id': 'm', 'nome_envelope': 'Mercado'}])),
      listaUsuariosProvider.overrideWith((ref) => Stream.value(const [{'id': 'u2', 'nome': 'Bia Souza'}])),
      transacoesStreamProvider.overrideWith((ref) => Stream.value([lancada])),
      limiteMesProvider.overrideWith((ref) => const AsyncValue<LimiteMes>.loading()),
      perfilUsuarioLogadoProvider.overrideWith(_Perfil.new),
      cartoesProvider.overrideWith((ref) async => const [Cartao.padrao]),
      ligarCompraProvider.overrideWithValue((c, l) async {
        ligados.add('$c=$l');
        return true;
      }),
    ],
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: nossoBolsoTheme(),
      builder: (c, f) => MediaQuery(data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(letra)), child: f!),
      home: Consumer(builder: (c, ref, _) {
        ref..watch(perfilUsuarioLogadoProvider)..watch(envelopesProvider)..watch(listaUsuariosProvider);
        return Scaffold(body: TextButton(onPressed: () => showModalBottomSheet(context: c, isScrollControlled: true, builder: (_) => SheetCompra(captura: aviso)), child: const Text('abrir')));
      }),
    ),
  ));
  await t.pump();
  await t.tap(find.text('abrir'));
  await t.pumpAndSettle();
  await t.tap(find.text('Confirmar compra').last);
  await _passar(t); // a rodinha do botão gira atrás da pergunta: não assenta
  return ligados;
}

Future<void> _passar(WidgetTester t) async {
  for (var i = 0; i < 6; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

const _aviso = {'compra_id': 'c', 'supermercado': 'Emporio Aurora', 'valor_total': 45.07, 'data_compra': '2026-03-20', 'envelope_id': 'm', 'forma_pagamento': 'credito'};

void main() {
  Map<String, dynamic>? acha(Map<String, dynamic> t, double v, {String nome = '', String dia = '2026-03-20', bool admin = true}) =>
      compraParecida([t], valor: v, dia: DateTime.parse('${dia}T23:50:00'), descricao: nome, admin: admin);

  test('Mesmo valor em até 1 dia pergunta; fora disso só lança', () {
    expect(acha(_t(6.2, '2026-03-20', nome: 'Onibus'), 6.2, nome: 'Passe*abc'), isNotNull);
    expect(acha(_t(8, '2026-03-21'), 8), isNotNull);
    expect(acha(_t(8, '2026-03-19'), 8), isNotNull);
    expect(acha(_t(8, '2026-03-22'), 8), isNull);
    expect(acha(_t(8, '2026-03-18'), 8), isNull);
    expect(acha(_t(8, '2027-01-01'), 8, dia: '2026-12-31'), isNotNull);
  });

  test('Sem os centavos: só com o nome parecido', () {
    expect(acha(_t(45, '2026-03-20', nome: 'empório aurora lanche'), 45.07, nome: 'Emporio Aurora'), isNotNull);
    expect(acha(_t(45, '2026-03-20', nome: 'padaria'), 45.07, nome: 'Emporio Aurora'), isNull);
    expect(acha(_t(45, '2026-03-20', nome: 'Supermercado Estrela'), 45.07, nome: 'Supermercado Cometa'), isNull);
    expect(acha(_t(44, '2026-03-20', nome: 'Emporio Aurora'), 45.07, nome: 'Emporio Aurora'), isNull);
  });

  test('Receita, lixeira e lançamento reservado ficam fora; parcelada conta pelo total', () {
    expect(acha(_t(8, '2026-03-20', tipo: 'receita'), 8), isNull);
    expect(acha(_t(8, '2026-03-20', mais: {'deleted_at': 'x'}), 8), isNull);
    final r = _t(8, '2026-03-20', mais: {'visivel_apenas_admin': true});
    expect([acha(r, 8, admin: false), acha(r, 8)], [null, r]);
    expect(acha(_t(33.34, '2026-03-20', nome: 'Tênis · 1/3'), 100), isNotNull);
  });

  test('Com duas parecidas, mostra a mais próxima', () {
    final a = _t(8, '2026-03-19'), b = _t(8, '2026-03-20');
    expect(compraParecida([a, b], valor: 8, dia: DateTime(2026, 3, 20)), b);
  });

  test('Aviso de duas passagens iguais: mostra a que ainda não foi ligada', () {
    final a = _t(6.2, '2026-03-20', mais: {'origem_ref': 'x'}), b = _t(6.2, '2026-03-19');
    Map<String, dynamic>? qual(bool aviso) => compraParecida([a, b], valor: 6.2, dia: DateTime(2026, 3, 20), aviso: aviso);
    expect([qual(true), qual(false)], [b, a]);
  });

  testWidgets('É a mesma: liga ao lançamento e fecha', (t) async {
    final ligados = await _abrir(t, _t(45, '2026-03-20', nome: 'Empório Aurora, lanche'), _aviso);
    expect(find.text('É a mesma compra?'), findsOneWidget);
    expect(find.text('Bia já lançou:'), findsOneWidget);
    expect(find.text('Se for a mesma, corrijo para ${brl(45.07)}.'), findsOneWidget);
    await foto(t, '1-mesma-compra');
    await t.tap(find.text('É a mesma'));
    await t.pumpAndSettle();
    expect(ligados, ['c=t45.02026-03-20']);
    expect(find.byType(SheetCompra), findsNothing);
  });

  testWidgets('Voltar e conferir não grava nada e mantém a tela', (t) async {
    final ligados = await _abrir(t, _t(45.07, '2026-03-20', nome: 'Lanche', quem: 'u1'), _aviso);
    expect(find.text('Você já lançou:'), findsOneWidget);
    expect(find.textContaining('corrijo'), findsNothing);
    await t.tap(find.text('Voltar e conferir'));
    await t.pumpAndSettle();
    expect(ligados, isEmpty);
    expect(find.byType(SheetCompra), findsOneWidget);
  });

  testWidgets('Sem compra parecida, não pergunta', (t) async {
    await _abrir(t, _t(50, '2026-03-20'), _aviso);
    expect(find.text('É a mesma compra?'), findsNothing);
    await t.pumpAndSettle(const Duration(seconds: 1));
  });

  testWidgets('Cabe em tela pequena com letra grande', (t) async {
    await _abrir(t, _t(45, '2026-03-20', nome: 'Empório Aurora, lanche'), _aviso, letra: 1.5, largura: 320);
    expect(t.takeException(), isNull);
    await foto(t, '2-letra-grande');
  });

  group('Digitando', () {
    final hoje = DateTime.now().toIso8601String().substring(0, 10);
    late List<String> gravados;

    setUpAll(() async {
      await initializeDateFormatting('pt_BR');
      SharedPreferences.setMockInitialValues({});
      await Supabase.initialize(url: 'http://localhost', anonKey: 'teste', debug: false,
          authOptions: const FlutterAuthClientOptions(localStorage: EmptyLocalStorage(), autoRefreshToken: false, detectSessionInUri: false));
    });

    /// Digita R$ 8,00 no Pix, com R$ [lancado] já no extrato de hoje.
    Future<void> digitar(WidgetTester t, double lancado, Future<void> Function() depois) => http.runWithClient(() async {
          gravados = [];
          await t.runAsync(carregarLetras);
          await abrirJejum(t, ApiFalsa(p: respondido()), tela: const DespesaPassos(envelopeInicial: 'm'), mais: [
            perfilUsuarioLogadoProvider.overrideWith(_Perfil.new),
            listaUsuariosProvider.overrideWith((ref) => Stream.value(const [{'id': 'u2', 'nome': 'Bia Souza'}])),
            cartoesProvider.overrideWith((ref) async => const [Cartao.padrao]),
            transacoesStreamProvider.overrideWith((ref) => Stream.value([_t(lancado, hoje)])),
            envelopesProvider.overrideWith((ref) => Stream.value(const [{'id': 'm', 'nome_envelope': 'Mercado', 'valor_planejado': 500}])),
            limiteMesProvider.overrideWith((ref) => const AsyncValue<LimiteMes>.loading()),
          ]);
          for (final n in ['8', '0', '0']) {
            await tocar(t, find.widgetWithText(InkWell, n).first);
          }
          await tocar(t, find.text('Pronto'));
          await tocar(t, find.text('Pix ou débito'));
          await t.ensureVisible(find.text('Registrar'));
          await t.tap(find.text('Registrar'));
          await _passar(t);
          await depois();
          await _passar(t);
          await t.pump(const Duration(seconds: 6));
        }, () => MockClient((r) async {
              if (r.method != 'GET') gravados.add('${r.method} ${r.url.path}');
              return http.Response('{"id":"novo"}', 200);
            }));

    testWidgets('É a mesma: não grava de novo', (t) async {
      await digitar(t, 8, () async {
        expect(find.text('É a mesma compra?'), findsOneWidget);
        await t.tap(find.text('É a mesma'));
      });
      expect(gravados, isEmpty);
    });

    testWidgets('É outra: grava uma vez só', (t) async {
      await digitar(t, 8, () async => t.tap(find.text('É outra, pode lançar')));
      expect(gravados, ['POST /transacoes/']);
    });

    testWidgets('Nada parecido: grava direto, sem pergunta', (t) async {
      await digitar(t, 50, () async => expect(find.text('É a mesma compra?'), findsNothing));
      expect(gravados, ['POST /transacoes/']);
    });
  });
}
