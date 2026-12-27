import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:nosso_bolso_v3/core/cuidar/plano_alimentar/em_casa.dart' show itensDoPlano;
import 'package:nosso_bolso_v3/core/providers/guia_provider.dart';
import 'package:nosso_bolso_v3/core/providers/relogio_provider.dart';
import 'package:nosso_bolso_v3/core/providers/seu_dia_provider.dart' show contasDoMesTodasProvider;
import 'package:nosso_bolso_v3/core/providers/vigia_guia_provider.dart' show guiaAvisaProvider;
import 'package:nosso_bolso_v3/core/services/app_navigator.dart' show navigatorKey;
import 'package:nosso_bolso_v3/screens/guia/ajustes_guia.dart';
import 'package:nosso_bolso_v3/screens/guia/dia_inteiro.dart';
import 'package:nosso_bolso_v3/screens/guia/estudos_guia.dart';
import 'package:nosso_bolso_v3/screens/guia/guia_tela.dart';
import 'package:nosso_bolso_v3/screens/guia/mestrado_tela.dart';
import 'package:nosso_bolso_v3/screens/guia/montar_guia.dart';
import 'apoio_comida.dart';
import 'apoio_fotos.dart';
import 'apoio_treino.dart' show treinando;

final _seg = DateTime(2030, 5, 20);
DateTime _as(int h, [int m = 0]) => DateTime(2030, 5, 20, h, m);

const _rotina = {
  'pronta': true, 'fora': true, 'sem': 3, 'sab': 3, 'materias': ['ing', 'cur', 'mes'], 'curso': 'Desenho',
  'horas': {'acorda': 420, 'sai': 450, 'volta': 760, 'chega': 1030, 'deita': 1455},
};

Map<String, dynamic> _pessoa([Map<String, dynamic> r = _rotina]) => {
      ...respondido(an: {'peso': 75}), ...treinando(), 'rotina': r,
      'plano': planoRespondido({'cond': ['nada'], 'rem': ['nada'], 'quais': null, 'refs': ['cafe', 'almoco', 'lt', 'jantar']}),
    };

Future<(ProviderContainer, ApiFalsa)> _abrir(WidgetTester t, {DateTime? agora, Map<String, dynamic>? p, List<Map<String, dynamic>> d = const [], bool pagina = true, Widget tela = const GuiaTela(), double largura = 390, double texto = 1}) async {
  final a = ApiFalsa(p: p ?? _pessoa(), d: d)
    ..casaTem = casaCheia()
    ..extraTem = pagina ? {'titulo': 'Treino X', 'versao': 1, 'html': '<p>oi</p>', 'arquivos': <dynamic>[]} : {};
  final c = await abrirJejum(t, a, tela: tela, largura: largura, texto: texto, mais: [
    relogioProvider.overrideWith((_) => agora ?? _as(7, 6)),
    contasDoMesTodasProvider.overrideWithValue(const []),
  ]);
  await assentar(t);
  return (c, a);
}

/// O que ficou marcado no guia de hoje.
Map _marcado(ApiFalsa a) => ((a.ultima('dia') as (String, Map<String, dynamic>)).$2['guia'] as Map);
String? _agora(ProviderContainer c) => c.read(guiaProvider)!.agora?.chave;

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));

  testWidgets('café: diz o que comer, troca a receita e "Comi" entra no diário uma vez', (t) async {
    final (c, a) = await _abrir(t);
    expect(_agora(c), 'cafe');
    expect(find.text('Do seu plano alimentar'), findsOneWidget);
    final prato = c.read(guiaProvider)!.pratos['cafe']!, antes = prato.nome;
    for (final r in prato.receitas) {
      expect(r.itens.keys.where(itensDoPlano(prato.linhas).containsKey).length, greaterThanOrEqualTo(2), reason: r.nome);
    }
    if (find.text('Não tenho isso. Mostrar outra').evaluate().isNotEmpty) {
      await tocar(t, find.text('Não tenho isso. Mostrar outra'));
      expect(c.read(guiaProvider)!.pratos['cafe']!.nome, isNot(antes));
      await t.pump(const Duration(seconds: 7));
      await assentar(t);
    }
    await tocar(t, find.text('Comi'));
    final campos = (a.ultima('dia') as (String, Map<String, dynamic>)).$2;
    expect((campos['guia'] as Map)['fim'], {'cafe': 'fez'});
    expect([for (final x in campos['refeicoes'] as List) (x as Map)['q']], ['Café da manhã']);
    expect((campos['refeicoes'] as List).single['i'], isNotEmpty);
    await tocar(t, find.text('Desfazer'));
    expect(_marcado(a)['fim'], isNull);
    expect((a.ultima('dia') as (String, Map<String, dynamic>)).$2['refeicoes'], isEmpty);
    await t.pump(const Duration(seconds: 7));
  });

  testWidgets('almoço vem pronto: só diz como montar o prato', (t) async {
    await _abrir(t, agora: _as(11, 35));
    expect(find.text('Já vem pronto. É só montar o prato.'), findsOneWidget);
    expect(find.textContaining('Como fazer:'), findsNothing);
    expect(find.textContaining('marmita', findRichText: true), findsNothing);
  });

  testWidgets('jantar pergunta quem faz antes de sugerir', (t) async {
    final (c, _) = await _abrir(t, agora: _as(18, 40), d: [{'data': '2030-05-20', 'guia': {'fim': {'mexer': 'fez', 'banho': 'fez', 'chegou': 'fez'}}}]);
    expect(_agora(c), 'jantar');
    expect(find.text('Quem faz o jantar hoje?'), findsOneWidget);
    expect(find.text('Do seu plano alimentar'), findsNothing);
    await tocar(t, find.text('Eu vou fazer'));
    expect(find.textContaining('Como fazer:'), findsOneWidget);
    await tocar(t, find.text('Já está pronto'));
    expect(find.textContaining('Como fazer:'), findsNothing);
    expect(find.text('Do seu plano alimentar'), findsOneWidget);
  });

  testWidgets('sem plano alimentar o guia ainda lembra de comer e leva à entrevista', (t) async {
    final (_, a) = await _abrir(t, p: {..._pessoa()}..remove('plano'));
    expect(find.text('Café da manhã'), findsOneWidget);
    expect(find.text('Fazer o meu plano alimentar'), findsOneWidget);
    expect(find.text('Do seu plano alimentar'), findsNothing);
    await tocar(t, find.text('Comi'));
    expect((a.ultima('dia') as (String, Map<String, dynamic>)).$2.containsKey('refeicoes'), isFalse, reason: 'não inventa o que a pessoa comeu');
    await t.pump(const Duration(seconds: 7));
  });

  testWidgets('refeição e treino marcados em outra parte não são cobrados de novo', (t) async {
    final (c, _) = await _abrir(t, d: [{'data': '2030-05-20', 'refeicoes': [refeicao('Café da manhã', 'Pão', {'pao': 1})], 'treinos': [{'t': 'yoga', 'min': 10}]}]);
    expect(_agora(c), isNot('cafe'));
    expect(c.read(guiaProvider)!.d.acabou('mexer'), isTrue);
  });

  testWidgets('meia-noite: a página da conta aparece pelo nome dela', (t) async {
    final feitos = {for (final k in ['cabeca', 'luz', 'mes', 'cur', 'ing', 'livre']) k: 'fez'};
    final (c, a) = await _abrir(t, agora: DateTime(2030, 5, 21, 0, 2), d: [{'data': '2030-05-20', 'guia': {'fim': feitos}}]);
    expect(_agora(c), 'p3');
    expect(find.text('Treino X'), findsOneWidget);
    expect(find.text('Abrir o Treino X'), findsOneWidget);
    await tocar(t, find.text('Fiz'));
    expect((a.ultima('dia') as (String, Object?)).$1, '2030-05-20', reason: 'ainda é a noite de ontem');
    expect(_agora(c), 'deitar');
    expect(find.text('Daqui a 15 minutos'), findsNothing);
    await t.pump(const Duration(seconds: 7));
    await assentar(t);
    await tocar(t, find.text('Fui deitar'));
    expect(find.text('O dia acabou. O que você fez já valeu.'), findsOneWidget);
    await t.pump(const Duration(seconds: 7));
  });

  testWidgets('quem não tem a página não vê passo nem aviso dela', (t) async {
    final (c, _) = await _abrir(t, pagina: false, tela: const AvisosGuiaTela());
    expect(c.read(guiaProvider)!.passos.any((p) => p.tipo == 'pausa'), isFalse);
    expect(find.textContaining('Treino X'), findsNothing);
  });

  testWidgets('adiar, hoje não e dia leve; tudo se desfaz', (t) async {
    final (c, a) = await _abrir(t, agora: _as(17, 40));
    expect(_agora(c), 'mexer');
    await tocar(t, find.text('Daqui a 15 minutos'));
    expect((_marcado(a)['atraso'] as Map)['mexer'], greaterThanOrEqualTo(15));
    await tocar(t, find.text('Desfazer'));
    expect(_marcado(a), isEmpty);
    await tocar(t, find.text('Hoje estou com muito cansaço'));
    expect(c.read(guiaProvider)!.passos.firstWhere((p) => p.chave == 'mexer').minutos, 5);
    expect(c.read(guiaProvider)!.passos.where((p) => p.estudo).map((p) => p.minutos), [15]);
    await tocar(t, find.text('Voltar ao dia normal'));
    expect(c.read(guiaProvider)!.passos.where((p) => p.estudo).length, 3);
    await tocar(t, find.text('Hoje não'));
    expect((_marcado(a)['fim'] as Map)['mexer'], 'nao');
    await t.pump(const Duration(seconds: 7));
  });

  testWidgets('estudo guarda onde a pessoa parou, mesmo saindo da tela', (t) async {
    final (c, a) = await _abrir(t, agora: _as(19, 20), tela: const Scaffold(body: CartaoGuia()), d: [{'data': '2030-05-20', 'guia': {'fim': {'mexer': 'fez', 'banho': 'fez', 'jantar': 'fez', 'chegou': 'fez'}}}]);
    expect(_agora(c), 'ing');
    await tocar(t, find.text('Abrir o meu guia'));
    await t.enterText(find.byType(TextField), 'Aula 4, minuto 10');
    navigatorKey.currentState!.pop();
    await assentar(t);
    expect(((a.ultima('perfil') as Map)['rotina'] as Map)['onde'], {'ing': 'Aula 4, minuto 10'});
  });

  testWidgets('montar: três passos e o guia começa', (t) async {
    final (c, a) = await _abrir(t, p: {..._pessoa()}..remove('rotina'));
    expect(find.text('Como são os seus dias de semana?'), findsOneWidget);
    expect(c.read(guiaAvisaProvider), isFalse);
    await tocar(t, find.text('Trabalho fora'));
    await tocar(t, find.text('Continuar: estudos'));
    await tocar(t, find.text('Inglês'));
    await tocar(t, find.text('Terminar e ligar o guia'));
    expect(c.read(guiaProvider)!.r.pronta, isTrue);
    expect(c.read(guiaProvider)!.r.horasNaSemana, 1);
    expect(c.read(guiaAvisaProvider), isTrue);
    expect(a.nomes, contains('perfil'));
    expect(find.text('Ver o dia inteiro'), findsOneWidget);
    await t.pump(const Duration(seconds: 7));
  });

  testWidgets('ajustes: 15 minutos mais cedo e desligar um assunto', (t) async {
    final (c, _) = await _abrir(t, tela: const AjustesGuia());
    await tocar(t, find.text('Mudar para 0h'));
    expect(c.read(guiaProvider)!.r.hora('deita'), 1440);
    await t.pump(const Duration(seconds: 7));
    await tocar(t, find.text('Avisos e água'));
    await tocar(t, find.text('Estudo'));
    expect(c.read(guiaProvider)!.r.desligados, {'estudo'});
    await tocar(t, find.text('Estudo'));
    expect(c.read(guiaProvider)!.r.desligados, isEmpty);
  });

  testWidgets('dia inteiro: um toque marca, outro desmarca', (t) async {
    final (c, _) = await _abrir(t, tela: const DiaInteiro());
    await tocar(t, find.textContaining('Beber água'));
    expect(c.read(guiaProvider)!.d.acabou('bom'), isTrue);
    await t.pump(const Duration(seconds: 7));
    await tocar(t, find.textContaining('Beber água'));
    expect(c.read(guiaProvider)!.d.acabou('bom'), isFalse);
  });

  for (final (nome, largura, texto) in const [('normal', 390.0, 1.0), ('estreito', 320.0, 1.0), ('grande', 320.0, 1.6)]) {
    testWidgets('cada passo e cada tela cabem ($nome)', (t) async {
      if (pastaFotos.isNotEmpty) await t.runAsync(carregarLetras);
      Future<void> ver(String n) async {
        if (pastaFotos.isNotEmpty) t.view.physicalSize = Size(largura, nome == 'grande' ? 2600 : 1500);
        await assentar(t);
        expect(t.takeException(), isNull, reason: n);
        expect(find.textContaining(RegExp('null|NaN')), findsNothing, reason: n);
        await foto(t, '${nome}_$n');
      }

      final (c, _) = await _abrir(t, largura: largura, texto: texto);
      final passos = c.read(guiaProvider)!.passos;
      expect(passos.length, greaterThan(15));
      final fim = <String, String>{};
      for (final p in passos) {
        await t.pumpWidget(const SizedBox());
        final (c2, _) = await _abrir(t, largura: largura, texto: texto, agora: _seg.add(Duration(minutes: p.inicio)), d: [{'data': '2030-05-20', 'guia': {'fim': {...fim}, 'jantar': 'eu', 'bike': false}}]);
        expect(_agora(c2), p.chave);
        await ver('passo_${p.inicio.toString().padLeft(4, '0')}_${p.chave}');
        fim[p.chave] = 'fez';
      }
      for (final (i, tela) in const [MontarGuia(), AjustesGuia(), AvisosGuiaTela(), EstudosTela(), MestradoTela(), DiaInteiro(), Scaffold(body: SafeArea(child: CartaoGuia()))].indexed) {
        await t.pumpWidget(const SizedBox());
        await _abrir(t, largura: largura, texto: texto, tela: tela);
        await ver('tela$i');
      }
    });
  }
}
