import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/core/plano/plano_mensal.dart';
import 'package:nosso_bolso_v3/core/plano/plano_mes.dart';
import 'package:nosso_bolso_v3/core/providers/plano_provider.dart';
import 'package:nosso_bolso_v3/core/providers/transacoes_provider.dart';
import 'package:nosso_bolso_v3/core/providers/usuarios_provider.dart';
import 'package:nosso_bolso_v3/screens/lancar/sheet_receita.dart';
import 'package:nosso_bolso_v3/screens/planejar/widgets/receitas_plano_card.dart';
import 'package:nosso_bolso_v3/ui/theme/nb_theme.dart';
import 'apoio_fotos.dart';

const _salario = {'id': 's', 'mes': '2026-12', 'nome': 'Salário', 'tipo': 'dinheiro', 'dia': 30, 'valor': 5000.0, 'recebido': false};
const _aluguel = {'id': 'a', 'mes': '2027-01', 'nome': 'Aluguel', 'tipo': 'eventual', 'dia': 15, 'valor': 1000.0, 'recebido': true};
const _vale = {'id': 'v', 'mes': '2027-01', 'nome': 'Vale', 'tipo': 'vale', 'valor': 600.0, 'recebido': false};

class _Perfil extends PerfilUsuarioNotifier {
  @override
  Future<Map<String, dynamic>?> build() async => {'id': 'u1', 'nome': 'Ana', 'familia_id': 'f1'};
}

void main() {
  Future<void> abrir(WidgetTester t) async {
    t.view.physicalSize = const Size(780, 1500);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    final r = receitasDoPlano(const [_aluguel, _vale], const [_salario]);
    await t.pumpWidget(ProviderScope(
      overrides: [
        perfilUsuarioLogadoProvider.overrideWith(_Perfil.new),
        transacoesStreamProvider.overrideWith((ref) => Stream.value(const [
              {'id': 'x', 'tipo': 'receita', 'valor': 1000.0, 'data': '2027-01-15', 'descricao': 'Aluguel · Ana'},
            ])),
        limiteMesProvider.overrideWith((ref) => AsyncValue.data(LimiteMes(mes: '2027-01', receitas: const [], contasDoMes: const [], compromissos: const [], envelopes: const [], compras: const []))),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: nossoBolsoTheme(),
        home: Scaffold(body: Consumer(builder: (_, ref, __) {
          ref.watch(transacoesStreamProvider);
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: ReceitasPlanoCard(
              plano: PlanoMensal(mes: '2027-01', rascunho: false, categorias: const [], receitas: r.certas, incertas: r.incertas, contas: const [], faturas: const [], parcelas: 0, reservas: const [], pendentes: const []),
            ),
          );
        })),
      ),
    ));
    await t.pumpAndSettle();
  }

  testWidgets('Já caiu no salário de dezembro abre a folha do Lançar, no mês dele', (t) async {
    if (pastaFotos.isNotEmpty) await t.runAsync(carregarLetras);
    await abrir(t);
    await foto(t, '0-planejar');
    expect(find.text('Já caiu'), findsOneWidget); // só o salário: o aluguel já caiu e o vale tem conta própria
    await t.tap(find.text('Já caiu'));
    await t.pumpAndSettle();
    final folha = t.widget<SheetReceita>(find.byType(SheetReceita));
    expect((folha.mes, folha.prevista!['id']), ('2026-12', 's'));
    expect(find.text('5000,00'), findsOneWidget);
  });

  testWidgets('Não caiu mostra o lançamento do Extrato antes de tirar', (t) async {
    await abrir(t);
    await t.tap(find.text('Não caiu'));
    await t.pumpAndSettle();
    expect(find.textContaining('em 15/01. Tirar de lá também?'), findsOneWidget);
    await t.tap(find.text('Cancelar'));
    await t.pumpAndSettle();
    expect(find.text('Não caiu'), findsOneWidget);
  });
}
