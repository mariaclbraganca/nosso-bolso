import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/core/plano/origem_orcamento.dart';
import 'package:nosso_bolso_v3/core/plano/plano_mensal.dart';
import 'package:nosso_bolso_v3/core/plano/plano_mes.dart';
import 'package:nosso_bolso_v3/core/providers/orcamento_mes_provider.dart';
import 'package:nosso_bolso_v3/core/providers/plano_mensal_provider.dart' show mesDeHoje;
import 'package:nosso_bolso_v3/core/providers/plano_provider.dart';
import 'package:nosso_bolso_v3/screens/sheets/sheet_envelope.dart';
import 'package:nosso_bolso_v3/ui/theme/nb_theme.dart';

LimiteMes mes({double salario = 1000, double gasto = 661.95, Map<String, dynamic>? novo, double gastoNovo = 0}) => LimiteMes(
      mes: mesDeHoje(),
      receitas: [{'nome': 'Salário', 'valor': salario, 'tipo': 'dinheiro'}],
      contasDoMes: const [],
      compromissos: const [],
      envelopes: [
        {'id': 'm', 'nome_envelope': 'Mercado', 'valor_planejado': 700},
        {'id': 'l', 'nome_envelope': 'Lazer', 'valor_planejado': 300},
        if (novo != null) novo,
      ],
      compras: [
        (valor: gasto, envelopeId: 'm', forma: 'pix'),
        if (gastoNovo > 0) (valor: gastoNovo, envelopeId: 'n', forma: 'pix'),
      ],
    );

void main() {
  test('sem ter de onde tirar: pode gastar só muda quando gasta', () {
    final antes = mes();
    expect(antes.podeGastar, closeTo(338.05, 0.01));
    final e = EfeitoCategoriaNova(antes, 500, null);
    expect(e.podeGastarDepois, closeTo(338.05, 0.01));
    expect(e.acimaDoQueResta, closeTo(161.95, 0.01));

    final novo = {'id': 'n', 'nome_envelope': 'Nova', 'valor_planejado': 0, 'estimativa_mes': 500};
    final criada = mes(novo: novo);
    expect(criada.podeGastar, closeTo(338.05, 0.01));
    expect(criada.estimativaAcimaDoQueResta, closeTo(161.95, 0.01));

    final gasta = mes(novo: novo, gastoNovo: 500);
    expect(gasta.podeGastar, closeTo(-161.95, 0.01));
    expect(gasta.foraDoOrcamento, 0);
    expect(gasta.semCobertura, 0);
  });

  test('sobra vem primeiro e é a única que faz o pode gastar subir', () {
    final l = mes(salario: 1200);
    final fontes = fontesDoMes(l);
    expect(fontes.map((f) => f.nome), ['Sobra do mês', 'Lazer', 'Mercado']);
    final sobra = EfeitoCategoriaNova(l, 150, fontes[0]);
    expect((sobra.coberto, sobra.semCobertura), (150, 0));
    expect(sobra.podeGastarDepois - sobra.podeGastarAntes, closeTo(150, 0.01));
    final lazer = EfeitoCategoriaNova(l, 500, fontes[1]);
    expect((lazer.coberto, lazer.semCobertura), (300, 200));
    expect(lazer.podeGastarDepois, lazer.podeGastarAntes);
    expect(fontesDoMes(l, exceto: 'l').map((f) => f.id), isNot(contains('l')));
  });

  test('estimativa parcial desconta o que já tem orçado ou já foi gasto', () {
    final novo = {'id': 'n', 'nome_envelope': 'Nova', 'valor_planejado': 200, 'estimativa_mes': 500};
    expect(mes(novo: novo).semCobertura, 300);
    expect(mes(novo: novo, gastoNovo: 350).semCobertura, 150);
    final c = CategoriaPlano(env: {...novo, 'valor_planejado': 0}, valor: 0);
    expect((c.noPlano, c.semCobertura), (true, 500));
  });

  test('estimativa do servidor entra no envelope sem mexer no orçado padrão', () {
    final r = aplicarOrcadoDoMes([{'id': 'n', 'valor_planejado': 500}, {'id': 'x', 'valor_planejado': 10}], {'n': 0}, {'n': 500});
    expect((r[0]['valor_planejado'], r[0]['estimativa_mes']), (0, 500));
    expect(r[1].containsKey('estimativa_mes'), false);
  });

  testWidgets('nova categoria pergunta de onde sai o valor', (t) async {
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 2.8;
    addTearDown(t.view.reset);
    await t.pumpWidget(ProviderScope(
      overrides: [limiteMesProvider.overrideWith((ref) => AsyncValue.data(mes()))],
      child: MaterialApp(theme: nossoBolsoTheme(), home: const Scaffold(body: SheetEnvelope())),
    ));
    await t.pumpAndSettle();
    expect(find.text('De onde sai o valor'), findsNothing);
    await t.enterText(find.byType(TextField).last, '500,00');
    await t.pumpAndSettle();
    expect(find.text('Ainda não sei'), findsOneWidget);
    expect(find.textContaining('A estimativa passa ${brl(161.95)}'), findsOneWidget);
    await t.ensureVisible(find.text('Ainda não sei'));
    await t.tap(find.text('Ainda não sei'));
    await t.pumpAndSettle();
    await t.tap(find.textContaining('Lazer · tem').last);
    await t.pumpAndSettle();
    expect(find.textContaining('Lazer cede ${brl(300)}. O total do mês não muda. Faltam ${brl(200)}'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
