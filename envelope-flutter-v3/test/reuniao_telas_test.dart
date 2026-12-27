import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:nosso_bolso_v3/core/providers/economia_provider.dart' show gastosDoMesProvider, metaGastoProvider;
import 'package:nosso_bolso_v3/core/providers/metas_provider.dart';
import 'package:nosso_bolso_v3/core/providers/reuniao_provider.dart';
import 'package:nosso_bolso_v3/screens/reuniao/alarme_tela.dart';
import 'package:nosso_bolso_v3/screens/reuniao/horario_reuniao.dart';
import 'package:nosso_bolso_v3/screens/reuniao/inicio_reuniao.dart';
import 'package:nosso_bolso_v3/screens/reuniao/passos.dart';
import 'package:nosso_bolso_v3/screens/reuniao/relatorio_inteiro.dart';
import 'package:nosso_bolso_v3/screens/reuniao/reuniao_tela.dart';
import 'apoio_comida.dart';
import 'apoio_fotos.dart';
import 'apoio_reuniao.dart';

Future<ProviderContainer> _abrir(WidgetTester t, Widget tela, ApiFalsa api, {DinheiroDaSemana? dinheiro, double largura = 390, double texto = 1, DateTime? agora}) => abrirJejum(t, api, largura: largura, texto: texto, tela: tela, mais: [
      relogioReuniaoProvider.overrideWithValue(agora ?? domingoTeste),
      dinheiroDaSemanaProvider.overrideWith((_) => dinheiro),
      metasProvider.overrideWith((_) async => [{'_id': 'm', 'nome': 'Viagem para a praia', 'valor_meta': 3000, 'valor_atual': 1350}]),
      metaGastoProvider.overrideWith((_, __) async => null),
      gastosDoMesProvider.overrideWith((_, __) => const []),
    ]);

ApiFalsa _api({bool vazia = false}) => ApiFalsa()
  ..reuniaoTem = reuniaoInventada(vazia: vazia)
  ..casaTem = casaCheia(tem: const [])
  ..familia = {'somados': 9, 'meta': 8, 'hoje': [], 'participo': true};

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));

  for (final (nome, largura, texto) in const [('normal', 390.0, 1.0), ('estreito', 320.0, 1.0), ('grande', 320.0, 1.6)]) {
    for (final (mes, vazia, dinheiro) in [('apertado', false, dinheiroInventado()), ('tranquilo', true, dinheiroInventado(tranquilo: true)), ('semnada', true, null)]) {
      testWidgets('os onze passos cabem: $mes ($nome)', (t) async {
        if (pastaFotos.isNotEmpty) await t.runAsync(carregarLetras);
        final a = _api(vazia: vazia);
        if (mes == 'semnada') a.reuniaoTem = {};
        final c = await _abrir(t, const ReuniaoTela(), a, dinheiro: dinheiro, largura: largura, texto: texto);
        for (var i = 0; i <= Passo.values.length; i++) {
          c.read(conversaProvider.notifier).state = (passo: i, evitar: const {}, lazer: 'parque');
          if (pastaFotos.isNotEmpty) t.view.physicalSize = Size(largura, nome == 'grande' ? 2400 : 1500);
          await assentar(t);
          expect(t.takeException(), isNull, reason: 'passo $i');
          expect(find.textContaining(RegExp('null|NaN|Infinity')), findsNothing, reason: 'passo $i');
          await foto(t, '${nome}_${mes}_${i.toString().padLeft(2, '0')}');
        }
      });
    }
    testWidgets('as outras telas cabem ($nome)', (t) async {
      if (pastaFotos.isNotEmpty) await t.runAsync(carregarLetras);
      for (final (i, tela) in const [InicioReuniao(), RelatorioInteiro(), HorarioReuniao(), AlarmeReuniaoTela(), RemarcarReuniao(), DomingosAnteriores()].indexed) {
        await t.pumpWidget(const SizedBox());
        await _abrir(t, tela, _api(), dinheiro: dinheiroInventado(), largura: largura, texto: texto);
        if (pastaFotos.isNotEmpty) t.view.physicalSize = Size(largura, nome == 'grande' ? 2400 : 1500);
        await assentar(t);
        expect(t.takeException(), isNull, reason: 'tela $i');
        await foto(t, '${nome}_tela$i');
      }
    });
  }

  testWidgets('da abertura ao fim: responde, julga um gasto, combina e guarda o retrato', (t) async {
    final a = _api();
    final c = await _abrir(t, const ReuniaoTela(), a, dinheiro: dinheiroInventado());
    await tocar(t, find.text('Não deu').first);
    var (metodo, caminho, corpo) = a.ultima('reuniao') as (String, String, Map<String, dynamic>?);
    expect((metodo, caminho, corpo!['como']), ('PUT', '/combinados/comb-antigo1', 'nao'));
    for (var i = 0; i < 3; i++) {
      await tocar(t, find.textContaining('Continuar: '));
    }
    expect(find.textContaining('acima do costume'), findsWidgets);
    await tocar(t, find.text('Dava para evitar'));
    c.read(conversaProvider.notifier).update((x) => (passo: 10, evitar: x.evitar, lazer: x.lazer));
    await assentar(t);
    await tocar(t, find.text('Procurar uma opção mais barata para Padaria'));
    (metodo, caminho, corpo) = a.ultima('reuniao') as (String, String, Map<String, dynamic>?);
    expect((metodo, corpo!['quem'], corpo['dia']), ('PUT', '', hojeTeste(5)));
    await tocar(t, find.text('Bia'));
    await tocar(t, find.text('Quarta'));
    (metodo, caminho, corpo) = a.ultima('reuniao') as (String, String, Map<String, dynamic>?);
    expect((corpo!['quem'], corpo['dia']), ('u2', hojeTeste(3)));
    await t.pump(const Duration(seconds: 7)); // o aviso com Desfazer sai da frente
    await assentar(t);
    a.reuniaoTem = c.read(reuniaoProvider).requireValue.m; // o servidor guardou
    await tocar(t, find.text('Terminar a reunião'));
    expect(find.text('O que ficou combinado'), findsOneWidget);
    expect(find.textContaining('Bia, quarta'), findsOneWidget);
    (metodo, caminho, corpo) = a.ultima('reuniao') as (String, String, Map<String, dynamic>?);
    expect((metodo, caminho), ('PUT', '/semanas/${hojeTeste()}'));
    expect(corpo!.keys, unorderedEquals(['gasto', 'fecha', 'combinado']));
  });

  testWidgets('no máximo três combinados, e tirar tem volta', (t) async {
    final a = _api();
    final c = await _abrir(t, const ReuniaoTela(), a, dinheiro: dinheiroInventado());
    c.read(conversaProvider.notifier).state = (passo: 10, evitar: const {}, lazer: '');
    await assentar(t);
    for (final x in ['Separar o lanche da reunião de segunda', 'Comprar folha verde']) {
      await tocar(t, find.text(x));
    }
    await tocar(t, find.textContaining('Gastar até'));
    expect(find.text('Falar ou escrever outro'), findsNothing);
    await tocar(t, find.text('Tirar este combinado'));
    expect(c.read(reuniaoProvider).requireValue.novos(domingoTeste).length, 2);
    await tocar(t, find.text('Desfazer'));
    expect(c.read(reuniaoProvider).requireValue.novos(domingoTeste).length, 3);
  });

  testWidgets('a semana de alguém só aparece se a pessoa mostrar; ninguém é apontado nos gastos', (t) async {
    final a = _api();
    final c = await _abrir(t, const ReuniaoTela(), a, dinheiro: dinheiroInventado());
    c.read(conversaProvider.notifier).state = (passo: 7, evitar: const {}, lazer: '');
    await assentar(t);
    expect(find.text('Caio'), findsNothing);
    await tocar(t, find.text('Mostrar a minha semana'));
    expect(a.ultima('reuniao').toString(), contains('sim: true'));
    c.read(conversaProvider.notifier).state = (passo: 3, evitar: const {}, lazer: '');
    await assentar(t);
    for (final n in ['Teste', 'Bia', 'Caio']) {
      expect(find.textContaining(n), findsNothing);
    }
  });

  testWidgets('sem internet volta como estava; fora do domingo mostra a próxima', (t) async {
    final a = _api();
    final c = await _abrir(t, const HorarioReuniao(), a, dinheiro: null);
    a.semInternet = true;
    await tocar(t, find.byTooltip('Uma hora mais tarde'));
    expect(c.read(reuniaoProvider).requireValue.hora, 18);
    await t.pump(const Duration(seconds: 6)); // o aviso do topo some
    a.semInternet = false;
    await tocar(t, find.byTooltip('Uma hora mais tarde'));
    expect(find.text('19h'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await _abrir(t, const InicioReuniao(), _api(), agora: DateTime(2030, 5, 22, 9));
    expect(find.text('A próxima é domingo, dia 26, às 18h'), findsOneWidget);
  });

  testWidgets('hoje não vai dar: a troca vale para o domingo de hoje', (t) async {
    final a = _api();
    await _abrir(t, const AlarmeReuniaoTela(), a);
    await tocar(t, find.text('Hoje não vai dar'));
    await tocar(t, find.text('Amanhã, às 18h'));
    expect(a.ultima('reuniao').toString(), contains('{pular: ${hojeTeste()}, em: ${hojeTeste(1)}T18}'));
  });
}
