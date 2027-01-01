import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/core/plano/plano_mes.dart';
import 'package:nosso_bolso_v3/core/plano/receita_recebida.dart';
import 'package:nosso_bolso_v3/core/providers/mes_provider.dart';
import 'package:nosso_bolso_v3/core/providers/plano_provider.dart';
import 'package:nosso_bolso_v3/core/providers/transacoes_provider.dart';
import 'package:nosso_bolso_v3/core/providers/usuarios_provider.dart';
import 'package:nosso_bolso_v3/screens/lancar/sheet_receita.dart';
import 'package:nosso_bolso_v3/ui/theme/nb_theme.dart';
import 'apoio_fotos.dart';

const _salario = {'id': 'sal', 'mes': '2026-12', 'nome': 'Salário', 'tipo': 'dinheiro', 'dia': 30, 'valor': 5000.0, 'recebido': false, 'destino': 'mes'};
const _vale = {'id': 'vale', 'nome': 'Vale', 'tipo': 'vale', 'valor': 600.0, 'recebido': false};
final _hoje = diaIso(DateTime.now());

class _Perfil extends PerfilUsuarioNotifier {
  @override
  Future<Map<String, dynamic>?> build() async => {'id': 'u1', 'nome': 'Ana Souza', 'familia_id': 'f1'};
}

Future<List<(String, String, Map<String, dynamic>)>> _abrir(WidgetTester t,
    {Map<String, dynamic>? prevista, List<Map<String, dynamic>> extrato = const []}) async {
  final envios = <(String, String, Map<String, dynamic>)>[];
  t.view.physicalSize = const Size(780, 1300);
  t.view.devicePixelRatio = 2;
  addTearDown(t.view.reset);
  await t.pumpWidget(ProviderScope(
    overrides: [
      mesAtualProvider.overrideWith((ref) => '2027-01'),
      perfilUsuarioLogadoProvider.overrideWith(_Perfil.new),
      transacoesStreamProvider.overrideWith((ref) => Stream.value(extrato)),
      enviarReceitaProvider.overrideWithValue((m, r, d) async => envios.add((m, r, d))),
      limiteMesProvider.overrideWith((ref) => AsyncValue.data(LimiteMes(mes: '2027-01', receitas: const [_salario, _vale], contasDoMes: const [], compromissos: const [], envelopes: const [], compras: const []))),
    ],
    child: MaterialApp(debugShowCheckedModeBanner: false, theme: nossoBolsoTheme(), home: Scaffold(body: Consumer(builder: (_, ref, __) {
          ref.watch(perfilUsuarioLogadoProvider); // no app, já está carregado
          return SheetReceita(prevista: prevista, mes: prevista == null ? null : '2026-12');
        }))),
  ));
  await t.pump();
  await t.pump();
  return envios;
}

void main() {
  testWidgets('O salário aparece em Registrar receita; o vale não', (t) async {
    await _abrir(t);
    expect(find.textContaining('Salário ·'), findsOneWidget);
    expect(find.textContaining('Vale ·'), findsNothing);
  });

  testWidgets('Já caiu: abre preenchido, marca no plano e soma no saldo com o dia', (t) async {
    if (pastaFotos.isNotEmpty) await t.runAsync(carregarLetras);
    final envios = await _abrir(t, prevista: _salario);
    expect(find.text('Salário caiu'), findsOneWidget);
    expect(find.text('5000,00'), findsOneWidget);
    expect(find.text('O plano já contava com esta renda. Agora ela também soma no saldo.'), findsOneWidget);
    await foto(t, '1-ja-caiu');
    await t.tap(find.text('Confirmar recebimento'));
    await t.pump();
    expect([for (final e in envios) '${e.$1} ${e.$2}'], ['PATCH /plano/entradas/sal', 'POST /transacoes/receita']);
    expect(envios.last.$3['data'], _hoje);
    expect(envios.last.$3['valor'], 5000);
    await t.pumpAndSettle(const Duration(seconds: 1));
  });

  testWidgets('Pix que já entrou: pergunta e não soma duas vezes', (t) async {
    if (pastaFotos.isNotEmpty) await t.runAsync(carregarLetras);
    final envios = await _abrir(t, prevista: _salario, extrato: [{'id': 't1', 'tipo': 'receita', 'valor': 5000.0, 'data': _hoje, 'descricao': 'Pix recebido: Empresa'}]);
    expect(find.text('É este dinheiro aqui?'), findsOneWidget);
    await t.tap(find.text('Confirmar recebimento'), warnIfMissed: false);
    await t.pump();
    expect(envios, isEmpty); // sem resposta, não grava
    await t.tap(find.text('É este mesmo'));
    await t.pump();
    await foto(t, '2-pix-ja-entrou');
    await t.tap(find.text('Confirmar recebimento'));
    await t.pump();
    expect([for (final e in envios) e.$1], ['PATCH']);
    await t.pumpAndSettle(const Duration(seconds: 1));
  });

  testWidgets('É outro dinheiro: soma normalmente', (t) async {
    final envios = await _abrir(t, prevista: _salario, extrato: [{'id': 't1', 'tipo': 'receita', 'valor': 5000.0, 'data': _hoje, 'descricao': 'Outro'}]);
    await t.tap(find.text('É outro'));
    await t.pump();
    await t.tap(find.text('Confirmar recebimento'));
    await t.pump();
    expect(envios.length, 2);
    await t.pumpAndSettle(const Duration(seconds: 1));
  });

  test('Não caiu: só acha o lançamento desta receita, no mês dela', () {
    Map<String, dynamic> r(String id, String data, String desc) => {'id': id, 'tipo': 'receita', 'valor': 1000.0, 'data': data, 'descricao': desc};
    final l = [r('nov', '2026-11-15', 'Aluguel · Ana'), r('pix', '2026-12-15', 'Pix recebido: João')];
    expect(lancamentoDaReceita(l, 'Aluguel', 1000, '2026-12'), isNull);
    expect(lancamentoDaReceita([...l, r('dez', '2026-12-15', 'Aluguel · Ana')], 'Aluguel', 1000, '2026-12')?['id'], 'dez');
    expect(receitaParecida(l, 1000, DateTime(2026, 12, 30)), isNull); // 15 dias: longe demais
  });
}
