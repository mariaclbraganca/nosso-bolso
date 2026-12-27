import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/core/cuidar/anamnese.dart';
import 'package:nosso_bolso_v3/core/cuidar/cardapio.dart';
import 'package:nosso_bolso_v3/core/cuidar/despensa/comidas.dart';
import 'package:nosso_bolso_v3/core/cuidar/plano_alimentar/em_casa.dart';
import 'package:nosso_bolso_v3/core/cuidar/plano_alimentar/montar.dart';
import 'package:nosso_bolso_v3/core/cuidar/plano_alimentar/respostas.dart';
import 'package:nosso_bolso_v3/core/cuidar/plano_alimentar/trocas.dart';
import 'package:nosso_bolso_v3/core/providers/plano_alimentar_provider.dart';
import 'package:nosso_bolso_v3/screens/cuidar/alimentacao/navegacao.dart';
import 'apoio_comida.dart';
import 'apoio_fotos.dart';

RespostasPlano _p([Map<String, dynamic> r = const {}]) => RespostasPlano(
    {'obj': 'energia', 'sexo': 'm', 'dia': 'sentado', 'cond': ['nada'], 'rem': ['nada'], 'refs': ['cafe', 'almoco', 'lt', 'jantar'], ...r}, Anamnese(respostas: const {'ok': true, 'idade': 38, 'altura': 170, 'peso': 75}));

void main() {
  test('toda comida do plano tem um alimento para a lista do mercado', () {
    for (final k in trocas.keys) {
      final e = pedidoDeCompra([k]).entries.single;
      expect(e.value['levar'], true);
      if (!comidas.containsKey(e.key)) expect(chaveDe('${e.value['nome']}'), e.key, reason: k);
    }
  });

  test('tem, acabou e não sei', () {
    expect(emCasa('salada', {'alface': false, 'tomate': true}), EmCasa.tem);
    expect(emCasa('salada', {'alface': false}), EmCasa.acabou);
    expect(emCasa('salada', {'alface': false, 'tomate': null}), EmCasa.naoSei);
    expect(emCasa('arroz', const {}), EmCasa.naoSei);
    final dia = PlanoDoDia(_p());
    expect(semCerteza(dia, const {}, EmCasa.naoSei).toSet().length, semCerteza(dia, const {}, EmCasa.naoSei).length);
  });

  List<Receita> todas(RespostasPlano p, {Momento m = const Momento(hora: 12), List<Receita> mais = const []}) {
    final d = PlanoDoDia(p);
    return [for (final e in d.refeicoes.entries) ...receitasDaRefeicao(p, m, [...receitasBase, ...mais], e.key, e.value, quantas: 50)];
  }

  test('receita só entra quando cabe na refeição e nunca com o que faz mal', () {
    expect(todas(_p()), isNotEmpty);
    const contemItem = {'ovo': ['ovos', 'doce'], 'leite': ['leite', 'queijo', 'iogurte', 'doce', 'pizza'], 'gluten': ['pao', 'macarrao', 'aveia', 'doce', 'pizza'], 'peixe': ['peixe']};
    for (final MapEntry(key: a, value: itens) in contemItem.entries) {
      for (final campo in const ['alerg', 'evita']) {
        for (final r in todas(_p({campo: [a]}))) {
          expect(r.itens.keys.any(itens.contains), false, reason: '$campo $a: ${r.nome}');
        }
      }
    }
    for (final r in todas(_p({'mcarne': 'nao'}))) {
      expect(r.itens.keys.any(const ['carne', 'frango', 'peixe'].contains), false, reason: r.nome);
    }
    expect(todas(_p({'cond': ['rim']})), isEmpty);
    expect(todas(_p(), m: const Momento(hora: 12, freio: 'x')), isEmpty);
  });

  test('receita da família: na hora certa, e fora se há ingrediente desconhecido e alergia', () {
    Receita casa(String ing, List<String> mom) => receitaDaCasa({'chave': 'x', 'nome': 'Frango da casa', 'ingredientes': ing, 'momentos': mom});
    bool tem(RespostasPlano p, Receita r) => todas(p, mais: [r]).any((x) => x.nome == r.nome);
    expect(tem(_p(), casa('frango\narroz\nfeijão', ['almoco'])), true);
    expect(tem(_p(), casa('frango\narroz\nfeijão', ['cafe'])), false);
    expect(tem(_p(), casa('frango\narroz\nshoyu', ['almoco'])), true);
    expect(tem(_p({'alerg': ['gluten']}), casa('frango\narroz\nshoyu', ['almoco'])), false);
  });

  Future<(ApiFalsa, ProviderContainer)> abrir(WidgetTester t, {double largura = 390, double texto = 1}) async {
    final r = planoRespondido({'cond': ['nada'], 'rem': ['nada'], 'quais': null, 'refs': ['cafe', 'almoco', 'lt', 'jantar']});
    final api = ApiFalsa(p: {...respondido(an: {'peso': 75}), 'plano': r})..casaTem = casaCheia(mais: {'arroz': {'tem': false, 'em': diaTexto()}});
    final c = await abrirComida(t, api, largura: largura, texto: texto);
    c.read(telaComidaProvider.notifier).state = TelaComida.plano;
    await assentar(t);
    return (api, c);
  }

  testWidgets('o que falta vai para a lista e dá para desfazer', (t) async {
    final (api, c) = await abrir(t);
    expect(find.textContaining('Tem em casa'), findsWidgets);
    expect(find.text('Acabou. Está na lista do mercado'), findsWidgets);
    expect(find.textContaining('Já na lista do mercado: arroz'), findsOneWidget);
    final botao = find.textContaining(RegExp('^Pôr .*na lista do mercado'));
    await tocar(t, botao);
    final pedido = api.ultima('alimentos') as Map;
    expect(pedido.values.every((x) => x['levar'] == true && x['tem'] == null), true);
    expect(pedido.containsKey('arroz'), false);
    expect(botao, findsNothing);
    await tocar(t, find.text('Desfazer'));
    expect(botao, findsOneWidget);
    expect(c.read(meuPlanoProvider)!.m.casa.tem('arroz'), false);
  });

  testWidgets('receita aberta pelo plano volta para o plano', (t) async {
    final (_, c) = await abrir(t);
    await tocar(t, find.text('Receitas que combinam').first);
    await tocar(t, find.textContaining(' minutos').first);
    expect(c.read(telaComidaProvider), TelaComida.ingredientes);
    await tocar(t, find.byTooltip('Voltar'));
    expect(c.read(telaComidaProvider), TelaComida.plano);
    expect(c.read(veioDoPlanoProvider), false);
  });

  for (final (l, x) in const [(390.0, 1.0), (320.0, 1.5)]) {
    testWidgets('cabe em $l com letra $x', (t) async {
      if (pastaFotos.isNotEmpty) await t.runAsync(carregarLetras);
      final (_, c) = await abrir(t, largura: l, texto: x);
      expect(t.takeException(), isNull);
      for (final alvo in ['O que falta em casa', 'Receitas que combinam']) {
        await t.ensureVisible(find.text(alvo).first);
        await assentar(t);
        await foto(t, '${l.round()}_${alvo.split(' ').first}');
      }
      c.read(linhaPlanoProvider.notifier).state = 'almoco-arroz';
      c.read(telaComidaProvider.notifier).state = TelaComida.planoTroca;
      await assentar(t);
      expect(t.takeException(), isNull);
      await foto(t, '${l.round()}_trocar');
    });
  }
}
