import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/screens/cuidar/pecas/folha.dart';
import 'package:nosso_bolso_v3/screens/sheets/comum.dart' show CascaSheet;
import 'package:nosso_bolso_v3/ui/components/nb_components.dart';

const _altura = 844.0, _teclado = 336.0;

Future<void> _abre(WidgetTester t, Future<void> Function(BuildContext) abrir) async {
  t.view.physicalSize = const Size(390, _altura);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(
      home: Scaffold(body: Builder(builder: (c) => TextButton(onPressed: () => abrir(c), child: const Text('abrir'))))));
  await t.tap(find.text('abrir'));
  await t.pumpAndSettle();
}

/// Toca no campo, abre o teclado e exige campo e pergunta acima dele.
Future<void> _confere(WidgetTester t, int i) async {
  final campo = find.byKey(ValueKey('c$i'));
  await t.ensureVisible(campo);
  await t.pumpAndSettle();
  await t.tap(campo);
  t.view.viewInsets = const FakeViewPadding(bottom: _teclado);
  await t.pumpAndSettle();
  expect(t.getRect(campo).bottom, lessThanOrEqualTo(_altura - _teclado));
  expect(t.getRect(find.text('Pergunta $i')).top, greaterThanOrEqualTo(0));
  expect(t.takeException(), isNull);
}

List<Widget> _campos(int n) => [
      for (var i = 0; i < n; i++) ...[Text('Pergunta $i'), TextField(key: ValueKey('c$i'))],
    ];

void main() {
  for (final n in [1, 6]) {
    testWidgets('folha do Cuidar com $n campo(s) fica acima do teclado', (t) async {
      await _abre(t, (c) => abrirFolha<void>(c, 'Título', (_, __) => _campos(n)));
      await _confere(t, n - 1);
    });

    testWidgets('janela de Finanças com $n campo(s) fica acima do teclado', (t) async {
      await _abre(t, (c) => abrirSheet<void>(c, CascaSheet(filhos: _campos(n), botao: const Text('Salvar'))));
      await _confere(t, n - 1);
      expect(t.getRect(find.text('Salvar')).bottom, lessThanOrEqualTo(_altura - _teclado));
    });
  }
}
