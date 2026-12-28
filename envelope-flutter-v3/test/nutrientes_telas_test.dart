import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/core/cuidar/nutrientes.dart';
import 'package:nosso_bolso_v3/screens/cuidar/alimentacao/navegacao.dart';
import 'package:nosso_bolso_v3/screens/cuidar/alimentacao/nutrientes_tela.dart';
import 'apoio_comida.dart';

void main() {
  testWidgets('da aba Meu até o cálcio, sem o que a pessoa evita', (t) async {
    t.view.physicalSize = const Size(390, 5200);
    final c = await abrirComida(t, ApiFalsa(p: respondido(comida: {'evita': ['leite', 'gluten']}))..casaTem = casaCheia());
    c.read(telaComidaProvider.notifier).state = TelaComida.meu;
    await assentar(t);
    await tocar(t, find.text('Vitaminas e minerais'));
    await assentar(t);
    expect(c.read(telaComidaProvider), TelaComida.nutrientes);
    await tocar(t, find.text('Cálcio'));
    await assentar(t);
    expect(find.textContaining('Couve'), findsWidgets);
    expect(find.textContaining('Iogurte'), findsNothing);
    expect(find.text('Tirei o que você evita.'), findsOneWidget);
  });

  testWidgets('os 27 abrem em tela pequena com letra grande', (t) async {
    t.view.physicalSize = const Size(320, 640);
    t.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    final c = await abrirComida(t, ApiFalsa(p: respondido()));
    for (final k in nutrientes.keys) {
      c.read(nutrienteProvider.notifier).state = k;
      c.read(telaComidaProvider.notifier).state = TelaComida.nutriente;
      await assentar(t);
      expect(t.takeException(), isNull, reason: k);
    }
  });
}
