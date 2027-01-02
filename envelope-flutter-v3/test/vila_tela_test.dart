import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/core/reino/ficha.dart';
import 'package:nosso_bolso_v3/screens/reino/vila_arte.dart';
import 'package:nosso_bolso_v3/screens/reino/vila_mapa.dart';
import 'package:nosso_bolso_v3/ui/theme/nb_theme.dart';

VilaArte _arte() => VilaArte(jsonDecode(File('assets/vila/vila.json').readAsStringSync()) as Map<String, dynamic>);

Future<List<Ficha>> _montar(WidgetTester t, {bool semMovimento = false}) async {
  final abertos = <Ficha>[], arte = _arte();
  t.view.physicalSize = const Size(390, 800);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(ProviderScope(
    child: MaterialApp(
      theme: nossoBolsoTheme(),
      home: MediaQuery(
        data: MediaQueryData(size: const Size(390, 800), disableAnimations: semMovimento),
        child: Scaffold(body: VilaMapa(arte: arte, periodo: 'tarde', linhas: const {'bolso': '2 para resolver'}, onAbrir: abertos.add)),
      ),
    ),
  ));
  return abertos;
}

void main() {
  test('o arquivo de desenhos tem os quatro períodos, os oito castelos e os cinco guardiões novos', () {
    final j = jsonDecode(File('assets/vila/vila.json').readAsStringSync()) as Map<String, dynamic>;
    expect((j['periodos'] as Map).keys, containsAll(['manha', 'tarde', 'entardecer', 'noite']));
    for (final p in (j['periodos'] as Map).values) {
      expect((p['castelos'] as Map).keys.toSet(), fichasDoReino.map((f) => f.id).toSet());
    }
    expect((j['interiores'] as Map).keys.toSet(), fichasDoReino.map((f) => f.id).toSet());
    expect((j['figuras'] as Map).keys.toSet(), {'astrix', 'ultrax', 'geronimo', 'happy', 'sweet'});
    for (final f in (j['figuras'] as Map).values) {
      expect((f['pivos'] as List).length, 4);
      expect((f['pivos'] as List).every((p) => p != null), isTrue);
    }
  });

  testWidgets('todos os desenhos montam: quatro períodos, oito salões e os guardiões', (t) async {
    final arte = _arte();
    for (final p in ['manha', 'tarde', 'entardecer', 'noite']) {
      final a = arte.periodo(p)..prepararChapa(2);
      expect(a.castelos.length, fichasDoReino.length);
      expect(a.chapa, isNotNull);
    }
    for (final f in fichasDoReino) {
      expect(arte.interior(f.id).todos, isNotEmpty);
    }
    expect(arte.figura(Guardiao.geronimo), isNotNull);
    expect(arte.figura(Guardiao.raposa), isNull);
  });

  testWidgets('a Vila desenha os castelos com placa e os guardiões andam sem erro', (t) async {
    await _montar(t);
    for (var i = 0; i < 120; i++) {
      await t.pump(const Duration(milliseconds: 50));
    }
    expect(t.takeException(), isNull);
    expect(find.text('Salão Encantado'), findsOneWidget);
    expect(find.text('Nosso Bolso'), findsOneWidget);
    expect(find.text('2 para resolver'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Nosso Bolso.*Guardião: Astrix')), findsOneWidget);
  });

  testWidgets('tocar no castelo faz a entrada completa e abre o módulo', (t) async {
    final abertos = await _montar(t);
    await t.pump(const Duration(milliseconds: 100));
    await t.tap(find.text('Nosso Bolso'));
    for (var i = 0; i < 100 && abertos.isEmpty; i++) {
      await t.pump(const Duration(milliseconds: 50));
    }
    expect(t.takeException(), isNull);
    expect(abertos.single.id, 'bolso');
    await t.pump(const Duration(milliseconds: 600));
  });

  testWidgets('o Salão Encantado abre depois do espetáculo do Geronimo', (t) async {
    final abertos = await _montar(t);
    await t.pump(const Duration(milliseconds: 100));
    await t.tap(find.text('Salão Encantado'));
    await t.pump(const Duration(milliseconds: 500));
    expect(abertos, isEmpty, reason: 'ainda está vindo pela estrada');
    for (var i = 0; i < 200 && abertos.isEmpty; i++) {
      await t.pump(const Duration(milliseconds: 50));
    }
    expect(t.takeException(), isNull);
    expect(abertos.single.id, 'familia');
    await t.pump(const Duration(milliseconds: 600));
  });

  testWidgets('um segundo toque pula a entrada', (t) async {
    final abertos = await _montar(t);
    await t.pump(const Duration(milliseconds: 100));
    await t.tap(find.text('Nosso Bolso'));
    await t.pump(const Duration(milliseconds: 120));
    await t.tapAt(const Offset(195, 400));
    await t.pump(const Duration(milliseconds: 50));
    expect(abertos.single.id, 'bolso');
    await t.pump(const Duration(seconds: 4));
    expect(abertos.length, 1);
  });

  testWidgets('com movimento reduzido, o castelo abre direto', (t) async {
    final abertos = await _montar(t, semMovimento: true);
    await t.pump(const Duration(milliseconds: 100));
    await t.tap(find.text('Nosso Bolso'));
    await t.pump(const Duration(milliseconds: 50));
    expect(abertos.single.id, 'bolso');
    await t.pump(const Duration(milliseconds: 600));
  });
}
