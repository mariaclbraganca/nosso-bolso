import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/core/futuro/sugestoes_custo.dart';
import 'package:nosso_bolso_v3/core/providers/futuro_provider.dart';
import 'package:nosso_bolso_v3/core/providers/metas_provider.dart';
import 'package:nosso_bolso_v3/core/providers/simulacoes_provider.dart';
import 'package:nosso_bolso_v3/core/services/app_navigator.dart';
import 'package:nosso_bolso_v3/screens/planos/futuro_screen.dart';
import 'package:nosso_bolso_v3/ui/theme/nb_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'apoio_futuro.dart';

void main() {
  Future<ProviderContainer> abrir(WidgetTester t, {double largura = 360, double texto = 1}) async {
    SharedPreferences.setMockInitialValues({});
    t.view.physicalSize = Size(largura, 780);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(ProviderScope(
      overrides: [
        futuroBaseProvider.overrideWithValue(AsyncValue.data(familia())),
        taxasCreditoProvider.overrideWith((ref) async => taxasPadrao),
        metasProvider.overrideWith((ref) async => const []),
      ],
      child: MaterialApp(
        theme: nossoBolsoTheme(),
        navigatorKey: navigatorKey,
        scaffoldMessengerKey: scaffoldMessengerKey,
        builder: (c, w) => MediaQuery(data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(texto)), child: w!),
        home: const FuturoScreen(),
      ),
    ));
    await t.pump(const Duration(milliseconds: 500));
    return ProviderScope.containerOf(t.element(find.byType(FuturoScreen)));
  }

  Future<void> tocar(WidgetTester t, Finder f) async {
    await t.ensureVisible(f.first);
    await t.pump();
    await t.tap(f.first);
    for (var i = 0; i < 4; i++) {
      await t.pump(const Duration(milliseconds: 250));
    }
    expect(t.takeException(), isNull);
  }

  testWidgets('próximos meses: falta, cenários, conta do mês e o time falando', (t) async {
    await abrir(t);
    expect(find.text('Quanto falta por mês em outubro'), findsOneWidget);
    expect(find.text(brl(1685.00)), findsOneWidget);
    expect(find.textContaining('Janeiro começa faltando ${brl(2475.00)}'), findsOneWidget);
    await tocar(t, find.text('Ouvir Sweet'));
    expect(find.textContaining('conquista de vocês'), findsOneWidget);
    await tocar(t, find.text('Como nos últimos 3 meses'));
    expect(find.text(brl(-3775.00)), findsOneWidget);
    await tocar(t, find.text('Janeiro'));
    expect(find.text('Renda certa'), findsOneWidget);
    expect(find.textContaining('quando cair na conta: Aluguel da casa'), findsOneWidget);
  });

  testWidgets('parcelas: ordem, situação e assinaturas', (t) async {
    await abrir(t);
    await tocar(t, find.text('Parcelas'));
    expect(find.textContaining('terminam Clínica e Bicicleta'), findsOneWidget);
    expect(find.text('Parcela 9 de 10 em janeiro. Termina em fevereiro'), findsOneWidget);
    expect(find.text('Todo mês, sem data para acabar'), findsNWidgets(4));
    await tocar(t, find.text('Dentista'));
    expect(find.text('Editar parcela'), findsOneWidget);
    expect(find.text('Total de parcelas'), findsOneWidget);
  });

  testWidgets('simulação: do objetivo ao plano, com desfazer', (t) async {
    final app = await abrir(t);
    await tocar(t, find.text('Simulações'));
    await tocar(t, find.text('Qualquer outra coisa'));
    await t.enterText(find.widgetWithText(TextField, 'O que é'), 'Festa');
    await tocar(t, find.text('Montar os custos'));
    expect(find.text('Falta orçar'), findsOneWidget);

    await tocar(t, find.textContaining('+ Outro custo'));
    await t.enterText(find.widgetWithText(TextField, 'O que é'), 'Salão');
    await tocar(t, find.text('Incluir'));
    expect(find.text('Incluir custo'), findsOneWidget); // sem valor não passa
    await t.enterText(find.widgetWithText(TextField, 'Valor'), '3000');
    await tocar(t, find.text('Incluir'));
    await t.pump(const Duration(seconds: 5));
    expect(find.text('Ainda não cabe'), findsOneWidget);
    expect(find.text('🏷️ Salão'), findsOneWidget);

    await tocar(t, find.text('Simular essa renda'));
    expect(find.text('Cabe'), findsOneWidget);
    expect(find.textContaining('Agora cabe! Festa em'), findsOneWidget);
    await tocar(t, find.text('Desfazer'));
    await t.pump(const Duration(seconds: 3)); // o confete termina
    expect(find.text('Ainda não cabe'), findsOneWidget);
    expect(app.read(simulacoesProvider).requireValue.single.rendaExtra, 0);

    await tocar(t, find.text('Excluir simulação'));
    expect(app.read(simulacoesProvider).requireValue, isEmpty);
    await tocar(t, find.text('Desfazer'));
    expect(app.read(simulacoesProvider).requireValue.single.nome, 'Festa');
    await t.pump(const Duration(seconds: 8));
  });

  testWidgets('cabe em tela estreita com letra grande', (t) async {
    await abrir(t, largura: 320, texto: 1.3);
    expect(t.takeException(), isNull);
    await tocar(t, find.text('Simulações'));
    await tocar(t, find.text('Carro'));
    await tocar(t, find.text('Montar os custos'));
    await tocar(t, find.textContaining('Preço do carro'));
    await t.enterText(find.widgetWithText(TextField, 'Valor'), '60000');
    await tocar(t, find.text('Incluir'));
    await tocar(t, find.text('Ver mês a mês'));
    await t.pump(const Duration(seconds: 8));
  });
}
