import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/screens/cuidar/alimentacao/navegacao.dart';
import 'package:nosso_bolso_v3/screens/cuidar/jejum/navegacao.dart';
import 'package:nosso_bolso_v3/screens/cuidar/pecas/guia_fala.dart';
import 'package:nosso_bolso_v3/screens/cuidar/pecas/raposa_tela.dart';
import 'package:nosso_bolso_v3/ui/theme/nb_theme.dart';
import 'package:nosso_bolso_v3/ui/unicorn/unicorn.dart';
import 'apoio_comida.dart';

final _contorno = find.byWidgetPredicate((w) => w is DecoratedBox && w.decoration is BoxDecoration && (w.decoration as BoxDecoration).border is Border && ((w.decoration as BoxDecoration).border! as Border).top.width == 4 && ((w.decoration as BoxDecoration).border! as Border).top.color == NBColors.ambarBarra);

void main() {
  const comida = {
    TelaComida.hoje: 'hoje', TelaComida.registrar: 'registrar', TelaComida.prato: 'prato', TelaComida.semana: 'semana', TelaComida.meu: 'meu',
    TelaComida.retrato: 'retrato', TelaComida.receitas: 'receitas', TelaComida.exames: 'exames',
  };
  testWidgets('comida: a raposa fala, explica e o contorno só aparece na primeira visita', (t) async {
    final c = await abrirComida(t, ApiFalsa(p: respondido())..casaTem = casaCheia()..recs = [omelete()]);
    c.read(pratoProvider.notifier).state = const Prato(qual: 'Almoço', itens: {'arroz': 4});
    for (final MapEntry(key: tela, value: k) in comida.entries) {
      c.read(telaComidaProvider.notifier).state = tela;
      await assentar(t);
      final (fala, mais) = falasDaRaposa[k]!;
      expect(t.widget<GuiaFala>(find.byType(GuiaFala)).quem, UnicornType.raposa, reason: k);
      expect(find.text(fala), findsOneWidget, reason: k);
      expect(_contorno, findsOneWidget, reason: k);
      await tocar(t, find.text('Explicar melhor'));
      expect(find.text(mais), findsOneWidget, reason: k);
    }
    for (final MapEntry(key: tela, value: k) in comida.entries) {
      c.read(telaComidaProvider.notifier).state = tela;
      await assentar(t);
      expect(_contorno, findsNothing, reason: 'segunda visita: $k');
    }
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('jejum: cada tela tem a fala dela, e o toque continua funcionando com o contorno', (t) async {
    final a = ApiFalsa(p: semCasos);
    final c = await abrirJejum(t, a);
    for (final (tela, k, marca) in const [(TelaJejum.planos, 'planos', true), (TelaJejum.corpo, 'comer', true), (TelaJejum.meu, 'meuJejum', false), (TelaJejum.agua, 'agua', true)]) {
      c.read(telaJejumProvider.notifier).state = tela;
      await assentar(t);
      expect(find.text(falasDaRaposa[k]!.$1), findsOneWidget, reason: k);
      expect(_contorno, marca ? findsOneWidget : findsNothing, reason: k);
    }
    await tocar(t, find.bySemanticsLabel('Bebi 250 ml'));
    expect(a.nomes, contains('dia'));
    await t.pumpWidget(const SizedBox());
  });

  test('as frases são curtas e sem travessão', () {
    for (final (a, b) in falasDaRaposa.values) {
      expect(a.length <= 110 && b.length <= 190 && !'$a$b'.contains('—'), true, reason: a);
    }
  });
}
