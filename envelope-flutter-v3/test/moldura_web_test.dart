import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/ui/moldura_web.dart';

void main() {
  Future<Size> medir(WidgetTester t, Size tela, {required bool web}) async {
    t.view.physicalSize = tela;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    late Size vista;
    await t.pumpWidget(MaterialApp(
        builder: (_, w) => MolduraWeb(web: web, child: w!),
        home: Builder(builder: (c) {
          vista = MediaQuery.sizeOf(c);
          return const SizedBox.expand(key: Key('app'));
        })));
    expect(t.getSize(find.byKey(const Key('app'))), vista);
    return vista;
  }

  testWidgets('no computador o app fica na largura de celular; no resto, tela toda', (t) async {
    expect(await medir(t, const Size(1200, 900), web: true), const Size(520, 900));
    expect(await medir(t, const Size(390, 844), web: true), const Size(390, 844));
    expect(await medir(t, const Size(1200, 900), web: false), const Size(1200, 900));
  });
}
