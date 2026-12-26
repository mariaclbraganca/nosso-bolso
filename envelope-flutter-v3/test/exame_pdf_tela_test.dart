import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'apoio_comida.dart';

/// A tela troca enquanto o PDF é lido: a leitura não pode se perder.
void main() {
  Future<void> abrirPdf(WidgetTester t, ApiFalsa a, AparelhoFalso ap) async {
    await abrirComida(t, a, aparelho: ap);
    await tocar(t, find.text('Tem exame de sangue?'));
    await t.tap(find.text('Abrir o PDF'));
    for (var i = 0; i < 4; i++) {
      await t.pump(); // a tela troca antes de o relógio andar, como no celular
    }
    expect(find.text('Lendo o exame'), findsOneWidget);
    for (var i = 0; i < 5; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets('abrir o PDF chega à tela de conferir com os números', (t) async {
    final ap = AparelhoFalso(pdf: File('test/dados/laudo_inventado.pdf').readAsBytesSync());
    await abrirPdf(t, ApiFalsa(p: respondido())..casaTem = casaCheia(), ap);
    expect(t.takeException(), isNull);
    expect(find.text('Lendo o exame'), findsNothing);
    expect(find.textContaining('Ferritina'), findsWidgets);
    await t.pump(const Duration(seconds: 5));
  });

  testWidgets('arquivo que não é PDF volta para os exames, sem travar', (t) async {
    final ap = AparelhoFalso()..pdf = null;
    ap.pdf = (File('pubspec.yaml').readAsBytesSync());
    await abrirPdf(t, ApiFalsa(p: respondido())..casaTem = casaCheia(), ap);
    expect(t.takeException(), isNull);
    expect(find.text('Lendo o exame'), findsNothing);
    await t.pump(const Duration(seconds: 5));
  });
}
