import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/core/cuidar/exercicio/aula.dart';
import 'package:nosso_bolso_v3/core/cuidar/exercicio/caminhada.dart';
import 'package:nosso_bolso_v3/core/cuidar/exercicio/semana_treino.dart';
import 'package:nosso_bolso_v3/screens/cuidar/exercicios/aulas_ultrax.dart';
import 'apoio_fotos.dart';
import 'apoio_treino.dart';

Map<String, dynamic> _chegou([List<Map<String, dynamic>> treinos = const []]) => {'data': diaTexto(0), 'chegada': {'como': 'bem', 'dor': <String>[]}, if (treinos.isNotEmpty) 'treinos': treinos};
Map<String, dynamic> _andando(int segundos, {int min = 10, int? pausaHa}) => {
      'de': DateTime.now().subtract(Duration(seconds: segundos)).toIso8601String(), 'min': min,
      if (pausaHa != null) 'pausa': DateTime.now().subtract(Duration(seconds: pausaHa)).toIso8601String(),
    };

void main() {
  test('O tempo conta pelo relógio, e a pausa não anda', () {
    final h = DateTime(2026, 5, 4, 9), c = Caminhada(de: h, minutos: 10);
    DateTime em(int s) => h.add(Duration(seconds: s));
    expect(c.horaDeVoltar(h), em(300));
    expect(c.horaDoFim(em(60)), em(600));
    final p = c.pausar(em(100));
    expect(p.andou(em(500)), 100);
    expect(p.horaDoFim(em(500)), null);
    final v = p.continuar(em(500));
    expect(v.andou(em(520)), 120);
    expect(v.horaDoFim(em(520)), em(1000));
    expect(Caminhada.ler(jsonDecode(jsonEncode(v.json)))!.andou(em(520)), 120);
    expect(c.andou(em(99999)), 600); // esqueceu aberto: não inventa minutos
    expect(Caminhada.ler(null), null);
  });

  test('As falas: começo, ritmo, volta e chegada; em casa, cada parte', () {
    final h = DateTime(2026, 5, 4, 9), c = Caminhada(de: h, minutos: 10), casa = Caminhada(de: h, minutos: 5, emCasa: true);
    String f(Caminhada x, int s) => falaDaCaminhada(x, h.add(Duration(seconds: s)));
    expect(f(c, 5), startsWith('Comece devagar'));
    expect(f(c, 120), startsWith('Ande em um ritmo'));
    expect(f(c, 300), falaVolta);
    expect(f(c, 600), falaChegou);
    expect([f(casa, 0), f(casa, 60), f(casa, 180), f(casa, 240)], [for (final p in passosEmCasa) p.$2]);
    expect(casa.horaDeVoltar(h), null);
  });

  test('Próximo tempo: leve sobe, pesado desce, com limites', () {
    expect([proximoTempo(10, 'leve'), proximoTempo(10, 'medida'), proximoTempo(10, 'pesado'), proximoTempo(5, 'pesado'), proximoTempo(40, 'leve')], [15, 10, 5, 5, 40]);
    expect(temposDeCaminhada(15), [5, 10, 15, 20]);
    expect(TreinoFeito(DateTime(2026), {'p': 'caminhada'}).treino, true);
  });

  test('As 21 aulas estão completas: vídeo, detalhe e voz de cada frase', () {
    const r = 'assets/exercicios';
    final aulas = {for (final e in (jsonDecode(File('$r/aulas.json').readAsStringSync()) as Map).entries) '${e.key}': Aula('${e.key}', (e.value as Map).cast<String, dynamic>())};
    final falas = jsonDecode(File('$r/falas.json').readAsStringSync()) as Map;
    void fala(String t) => expect(File('$r/fala/${falas[t]}').existsSync(), true, reason: t);
    void video(String? v) => v == null ? null : expect(File('$r/video/$v.mp4').existsSync(), true, reason: v);
    void close(String? c) => c == null ? null : expect(File('$r/close/$c.webp').existsSync(), true, reason: c);
    for (final a in aulas.values) {
      for (final p in a.partes) {
        for (final f in p.falas) {
          fala(f.texto);
          video(f.cena.video);
          close(f.cena.close);
          if (f.cena.parVideo case (final x, final y)) { video(x); video(y); }
          if (f.cena.parClose case (final x, final y)) { close(x); close(y); }
        }
      }
      video(a.video);
      [a.convite, ...a.comandos, ...a.contagem, ...a.segue, a.facil, a.dificil].forEach(fala);
    }
    expect({for (final g in gruposDeAula) ...g.$2}, aulas.keys.toSet());
    expect(aulas['crianca']!.respira, true);
    expect(aulas['arvore']!.doisLados, true);
  });

  testWidgets('Caminhada: prepara, começa, pausa e volta depois de fechar', (t) async {
    final api = ApiFalsa(p: treinando(), d: [_chegou()]), midia = MidiaFalsa();
    await abrirTreino(t, api, midia: midia);
    await tocar(t, find.text('Sair para caminhar'));
    expect(find.text('Diga a alguém de casa que você saiu.'), findsOneWidget);
    await tocar(t, find.text('Com alguém de casa'));
    expect(find.text('Diga a alguém de casa que você saiu.'), findsNothing);
    await tocar(t, find.text('5 minutos'));
    await tocar(t, find.text('Começar a caminhar'));
    expect(find.text('Caminhando'), findsOneWidget);
    expect(midia.falas, contains('Comece devagar, para esquentar o corpo.'));
    await tocar(t, find.text('Pausar'));
    expect(find.text('Continuar'), findsOneWidget);
    await tocar(t, find.byTooltip('Voltar'));
    expect(find.text('Voltar para a caminhada'), findsOneWidget);
    await fechar(t);
  });

  testWidgets('Caminhada terminada fica guardada e ajusta a próxima', (t) async {
    final api = ApiFalsa(p: treinando(ex: {'andando': _andando(700)}), d: [_chegou()]);
    await abrirTreino(t, api);
    await tocar(t, find.text('Voltar para a caminhada'));
    await assentar(t);
    expect(find.textContaining('Você andou 10 minutos'), findsOneWidget);
    await tocar(t, find.text('Foi leve'));
    final treinos = (api.ultima('dia') as (String, Map)).$2['treinos'] as List;
    expect(treinos.length, 1); // uma vez só
    expect(treinos.last, containsPair('como', 'leve'));
    expect(treinos.last, containsPair('min', 10));
    expect('${api.ultima('perfil')}', contains('cam_min: 15'));
    expect(find.text('Cuidado de hoje feito'), findsOneWidget);
    await fechar(t);
  });

  testWidgets('Bicicleta: cuidados próprios, tempo e semana', (t) async {
    final b = Caminhada(de: DateTime(2026), minutos: 20, bike: true);
    expect(falaDaCaminhada(b, DateTime(2026).add(const Duration(minutes: 2))), startsWith('Pedale'));
    expect([proximoTempo(40, 'leve', bike: true), proximoTempo(60, 'leve', bike: true)], [45, 60]);
    final api = ApiFalsa(p: treinando(ex: {'andando': null}), d: [_chegou()]);
    await abrirTreino(t, api);
    await tocar(t, find.text('Andar de bicicleta'));
    expect(find.text('Capacete na cabeça e água na bicicleta.'), findsOneWidget);
    expect(find.text('5 minutos'), findsNothing);
    await carregarLetras();
    await foto(t, 'c_bike');
    await tocar(t, find.text('Começar a pedalar'));
    expect(find.text('Pedalando'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    final fim = ApiFalsa(p: treinando(ex: {'andando': {..._andando(700), 'bike': true}}), d: [_chegou()]);
    await abrirTreino(t, fim);
    await tocar(t, find.text('Voltar para a bicicleta'));
    await assentar(t);
    expect(find.textContaining('Você pedalou 10 minutos'), findsOneWidget);
    await tocar(t, find.text('Foi leve'));
    expect('${fim.ultima('perfil')}', contains('bike_min: 15'));
    expect(((fim.ultima('dia') as (String, Map)).$2['treinos'] as List).single, containsPair('p', 'bicicleta'));
    await fechar(t);
  });

  testWidgets('Menos de um minuto não conta; cuidado de saúde não oferece caminhada', (t) async {
    final api = ApiFalsa(p: treinando(ex: {'andando': _andando(20)}), d: [_chegou()]);
    await abrirTreino(t, api);
    await tocar(t, find.text('Voltar para a caminhada'));
    await tocar(t, find.text('Terminar agora'));
    expect(find.text('Ficou para depois'), findsOneWidget);
    expect(api.nomes, isNot(contains('dia')));
    await t.pumpWidget(const SizedBox());
    await abrirTreino(t, ApiFalsa(p: treinando(entrevista: {'saude': ['cor']}), d: [_chegou()]));
    expect(find.text('Sair para caminhar'), findsNothing);
    await fechar(t);
  });

  testWidgets('Aulas do Ultrax: grupo, aula e volta', (t) async {
    await abrirTreino(t, ApiFalsa(p: treinando(), d: [_chegou()]));
    await tocar(t, find.text('Aulas do Ultrax'));
    await tocar(t, find.text('Soltar o corpo e dormir melhor'));
    await tocar(t, find.text('Postura da criança'));
    expect(find.text('Postura da criança'), findsWidgets);
    await fechar(t);
  });

  for (final (l, x, pre) in const [(390.0, 1.0, 'c'), (320.0, 1.5, 'cp')]) {
    testWidgets('Cabe em $l com letra $x', (t) async {
      await carregarLetras();
      Future<void> f(String n) async {
        expect(t.takeException(), isNull, reason: n);
        await foto(t, '${pre}_$n');
      }

      await abrirTreino(t, ApiFalsa(p: treinando(), d: [_chegou()]), largura: l, texto: x);
      await t.ensureVisible(find.text('Aulas do Ultrax'));
      await assentar(t);
      await f('hoje');
      await tocar(t, find.text('Aulas do Ultrax'));
      await f('grupos');
      await tocar(t, find.text('Cuidar das costas'));
      await f('aulas');
      await tocar(t, find.byTooltip('Voltar').last);
      await tocar(t, find.byTooltip('Voltar').last);
      await tocar(t, find.text('Sair para caminhar'));
      await f('antes');
      await tocar(t, find.text('Está chovendo ou não quero sair'));
      await f('casa');
      await tocar(t, find.byTooltip('Voltar').last);
      await tocar(t, find.text('Começar a caminhar'));
      await f('andando');
      await t.pumpWidget(const SizedBox());
      await abrirTreino(t, ApiFalsa(p: treinando(ex: {'andando': _andando(700)}), d: [_chegou()]), largura: l, texto: x);
      await tocar(t, find.text('Voltar para a caminhada'));
      await assentar(t);
      await f('fim');
      await fechar(t);
    });
  }
}
