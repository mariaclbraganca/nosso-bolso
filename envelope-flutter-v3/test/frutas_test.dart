import 'package:flutter/material.dart' show TextField;
import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/core/cuidar/alimentos.dart';
import 'package:nosso_bolso_v3/core/cuidar/cardapio.dart';
import 'package:nosso_bolso_v3/core/cuidar/despensa/comidas.dart';
import 'package:nosso_bolso_v3/core/providers/comida_provider.dart';
import 'package:nosso_bolso_v3/screens/cuidar/alimentacao/navegacao.dart';
import 'apoio_comida.dart';
import 'apoio_fotos.dart';

/// kcal por 100 g na tabela TACO.
const taco = {
  'maca': 56, 'laranja': 37, 'mamao': 45, 'manga': 51, 'uva': 53, 'melancia': 33, 'melao': 29, 'abacaxi': 48, 'morango': 30, 'pera': 53, 'abacate': 96, 'goiaba': 54, 'tangerina': 38,
  'ameixa': 53, 'pessego': 36, 'kiwi': 51, 'maracuja': 68, 'caqui': 71, 'figo': 41, 'acerola': 33, 'jabuticaba': 58, 'carambola': 46, 'jaca': 88, 'coco': 406,
};

void main() {
  test('cada fruta é reconhecida pelo nome, no singular e no plural', () {
    for (final MapEntry(key: k, value: a) in frutas.entries) {
      expect(entender(a.nome).itens.keys, [k], reason: a.nome);
      expect(entender('100 g de ${a.nome}').itens.keys, [k], reason: a.nome);
      expect(alimentos[k]!.grupo, Grupo.fruta);
    }
    for (final t in const ['mamões', 'melões', 'uvas', 'ameixas', 'maçãs', 'maracujás', 'ameixas secas']) {
      expect(entender(t).itens, isNotEmpty, reason: t);
    }
  });

  test('energia perto da tabela TACO', () => taco.forEach((k, v) {
        final a = alimentos[k]!;
        expect(a.energia, closeTo(v * a.peso / 100, 1.1), reason: k);
      }));

  test('toda fruta da despensa aponta para uma fruta do prato', () {
    for (final e in comidas.entries) {
      if (e.value.grupo == 'fruta' && e.value.prato.isNotEmpty) expect(alimentos[e.value.prato]?.grupo, Grupo.fruta, reason: e.key);
    }
  });

  test('quem não gosta de fruta não recebe receita de maçã', () {
    final m = receitasBase.firstWhere((r) => r.nome == 'Maçã com canela');
    expect(m.itens.keys, ['maca']);
    expect(const Momento(hora: 15, naoGosta: ['fruta']).pode(m), false);
  });

  Future<(ApiFalsa, dynamic)> abrir(WidgetTester t, {Map<String, dynamic>? lida, double largura = 390, double texto = 1}) async {
    final api = ApiFalsa(p: respondido(), d: [{'data': diaTexto(), 'refeicoes': []}])
      ..casaTem = casaCheia(mais: {'ameixa': {'tem': true, 'em': diaTexto()}})
      ..foto = lida ?? const {};
    final c = await abrirComida(t, api, largura: largura, texto: texto);
    await tocar(t, find.text('Registrar'));
    return (api, c);
  }

  Map refeicaoGuardada(ApiFalsa a) => (((a.ultima('dia') as (String, Map)).$2)['refeicoes'] as List).single as Map;

  testWidgets('escrever "Ameixa" guarda ameixa e pergunta só por ela', (t) async {
    final (api, _) = await abrir(t);
    await tocar(t, find.text('Escrever'));
    await t.enterText(find.byType(TextField), 'Ameixa');
    await tocar(t, find.text('Continuar'));
    expect(find.text('Ameixa'), findsWidgets);
    await tocar(t, find.text('Guardar'));
    final r = refeicaoGuardada(api);
    expect(r['t'], 'Ameixa');
    expect(r['g'], {'ameixa': 120});
    expect(find.text('Acabou algum destes?'), findsOneWidget);
    expect(find.text('Maçã'), findsNothing);
  });

  for (final (l, x) in const [(390.0, 1.0), (320.0, 1.5)]) {
    testWidgets('foto com "fruta": a pessoa diz qual é e o peso continua, $l', (t) async {
      if (pastaFotos.isNotEmpty) await t.runAsync(carregarLetras);
      final (_, c) = await abrir(t, largura: l, texto: x, lida: {'leu': true, 'itens': {'fruta': 2}, 'gramas': {'fruta': 150, 'maca': 130}});
      await tocar(t, find.text('Fotografar o prato'));
      await tocar(t, find.text('Abrir a câmera'));
      await assentar(t);
      expect({for (final e in c.read(pratoProvider)!.itens.entries) e.key: gramas(e.key, e.value)}, {'fruta': 150, 'maca': 130});
      await tocar(t, find.text('Dizer qual fruta foi'));
      expect(find.text('Tem em casa'), findsOneWidget);
      expect(t.takeException(), isNull);
      await foto(t, 'fruta_${l.round()}');
      await tocar(t, find.text('Ameixa'));
      expect({for (final e in c.read(pratoProvider)!.itens.entries) e.key: gramas(e.key, e.value)}, {'maca': 130, 'ameixa': 150});
      expect(find.text('Dizer qual fruta foi'), findsNothing);
      await foto(t, 'prato_${l.round()}');
    });
  }
}
