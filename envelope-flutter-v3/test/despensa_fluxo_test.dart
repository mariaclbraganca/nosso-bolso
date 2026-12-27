import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/core/providers/ajuda_provider.dart';
import 'package:nosso_bolso_v3/core/providers/casa_provider.dart';
import 'package:nosso_bolso_v3/core/providers/comida_provider.dart';
import 'package:nosso_bolso_v3/core/providers/cozinha_provider.dart';
import 'package:nosso_bolso_v3/core/providers/cupom_provider.dart';
import 'package:nosso_bolso_v3/core/services/midia_treino.dart';
import 'package:nosso_bolso_v3/screens/cuidar/alimentacao/navegacao.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'apoio_comida.dart';

class VozFalsa extends MidiaTreino {
  final ditos = <String>[];
  @override
  Future<bool> dizer(List<String> frases, {double ritmo = 1}) async {
    ditos.addAll(frases);
    return true;
  }

  @override
  Future<void> calar() async {}
}

Map<String, dynamic> lido(String linha, String chave, String nome, {bool novo = false, bool certo = true, num? quanto}) =>
    {'linha': linha, 'chave': chave, 'nome': nome, 'grupo': 'verde', 'quanto': quanto, 'novo': novo, 'certo': certo};

void main() {
  ApiFalsa pronta({Map<String, dynamic> mais = const {}, Map<String, dynamic> comida = const {}}) => ApiFalsa(p: respondido(comida: comida))..casaTem = casaCheia(mais: mais);
  Future<void> ir(WidgetTester t, ProviderContainer c, TelaComida x) async {
    c.read(telaComidaProvider.notifier).state = x;
    await assentar(t);
  }

  Future<void> sumirAviso(WidgetTester t) async {
    await t.pump(const Duration(seconds: 6));
    await assentar(t);
  }

  testWidgets('da fome à comida pronta: ingredientes primeiro, um passo por vez', (t) async {
    final api = pronta(), c = await abrirComida(t, api);
    await tocar(t, find.text('Despensa'));
    await tocar(t, find.text('Ver o que comer agora'));
    expect(find.text('Por que esta comida?'), findsOneWidget);
    await tocar(t, find.text('Quero esta. Me ensine a fazer'));
    expect(find.text('Quantas pessoas vão comer?'), findsOneWidget);
    expect(c.read(telaComidaProvider), TelaComida.ingredientes);
    await tocar(t, find.text('Me ensine o primeiro passo'));
    final n = c.read(cozinhaProvider).aberta!.passos.length;
    for (var i = 0; i < n; i++) {
      expect(find.text('Passo ${i + 1} de $n'), findsOneWidget);
      await tocar(t, find.textContaining('Já fiz.'));
    }
    expect(find.text('O que acabou?'), findsOneWidget);
    await tocar(t, find.text('Guardar nas comidas de sempre'));
    expect(c.read(minhaComidaProvider)!.deSempre, hasLength(1));
    await tocar(t, find.text('Terminar'));
    expect(c.read(telaComidaProvider), TelaComida.despensa);
    expect(c.read(cozinhaProvider).aberta, isNull);
  });

  testWidgets('sair no meio da receita não perde o passo', (t) async {
    final c = await abrirComida(t, pronta());
    final z = c.read(cozinhaProvider.notifier)..abrir('Sopa de legumes');
    z.mudar(c.read(cozinhaProvider).copia(passo: 2, separados: ['batata']));
    await assentar(t);
    final p = await SharedPreferences.getInstance();
    final guardado = p.getString('cuidar_cozinha_v1_u1')!;
    c.invalidate(cozinhaProvider);
    await ir(t, c, TelaComida.despensa);
    expect(guardado, contains('Sopa'));
    expect(find.text('Sopa de legumes. Parou no passo 3.'), findsOneWidget);
    await tocar(t, find.text('Continuar a receita'));
    expect(find.text('Passo 3 de 4'), findsOneWidget);
  });

  testWidgets('não tenho: vai para a lista, faz sem e o passo avisa', (t) async {
    final api = pronta(), c = await abrirComida(t, api);
    c.read(cozinhaProvider.notifier).abrir('Omelete de queijo e tomate');
    await ir(t, c, TelaComida.ingredientes);
    await tocar(t, find.bySemanticsLabel('Não tenho Tomate'));
    expect(api.ultima('alimentos'), {'tomate': {'tem': false}});
    await tocar(t, find.text('Fazer sem tomate'));
    expect(c.read(cozinhaProvider).sem, ['tomate']);
    await sumirAviso(t); // o aviso fica no topo por alguns segundos
    await tocar(t, find.text('Me ensine o primeiro passo'));
    expect(find.textContaining('Você está sem tomate'), findsOneWidget);
    await sumirAviso(t);
  });

  testWidgets('cupom: dúvida, alimento novo e só então a lista', (t) async {
    final api = pronta()
      ..foto = {
        'leu': true, 'cortado': false, 'fora': ['Detergente'],
        'itens': [lido('TOM. ITAL', 'tomate', 'Tomate', quanto: 1200), lido('CHUC XX', 'chuchu', 'Chuchu', certo: false), lido('PINHAO', 'pinhao', 'Pinhão', novo: true)],
      };
    final a = AparelhoFalso(), c = await abrirComida(t, api, aparelho: a);
    await ir(t, c, TelaComida.fotoCupom);
    await tocar(t, find.text('Abrir a câmera'));
    await assentar(t);
    expect(find.text('Que alimento é este?'), findsOneWidget);
    await tocar(t, find.text('Chuchu'));
    expect(find.text('Alimento novo'), findsOneWidget);
    await tocar(t, find.text('Sim, guardar'));
    expect(find.text('Detergente.'), findsOneWidget);
    await tocar(t, find.text('Guardar 3 na despensa'));
    final p = api.ultima('alimentos') as Map;
    expect(p['tomate'], {'tem': true, 'fora': false, 'quanto': 1200});
    expect(p['pinhao'], {'tem': true, 'fora': false, 'nome': 'Pinhão', 'grupo': 'verde'});
    expect(c.read(casaProvider).valueOrNull!.tem('pinhao'), isTrue);
    expect(c.read(cupomProvider).estado, EstadoCupom.nada);
    expect(a.apagadas, contains('C:/nao/existe.jpg-guardada'));
    await sumirAviso(t);
  });

  testWidgets('cupom que não foi lido guarda a foto e tenta de novo', (t) async {
    final api = pronta(), c = await abrirComida(t, api);
    await ir(t, c, TelaComida.fotoCupom);
    await tocar(t, find.text('Abrir a câmera'));
    await assentar(t);
    expect(api.nomes.where((n) => n == 'ler').length, 2, reason: 'tenta de novo sozinho uma vez');
    expect(find.textContaining('A sua foto está guardada'), findsOneWidget);
    expect(c.read(cupomProvider).foto, isNotNull);
    await tocar(t, find.text('Tentar mais tarde'));
    expect(find.text('O cupom ainda não foi lido'), findsOneWidget);
    api.foto = {'leu': true, 'itens': [lido('ARROZ', 'arroz', 'Arroz')], 'fora': [], 'cortado': false};
    await tocar(t, find.text('Tentar de novo'));
    await assentar(t);
    expect(find.text('Guardar 1 na despensa'), findsOneWidget);
  });

  testWidgets('escrever: duas letras, a pergunta segue na tela e o novo entra', (t) async {
    final api = pronta(), c = await abrirComida(t, api);
    await ir(t, c, TelaComida.escreverCompras);
    await t.enterText(find.byType(TextField), 'ch');
    await assentar(t);
    await tocar(t, find.text('Chuchu'));
    await t.enterText(find.byType(TextField), 'pinhão');
    await assentar(t);
    expect(find.textContaining('como alimento novo'), findsOneWidget);
    expect(c.read(cozinhaProvider).escritos, ['chuchu'], reason: 'o que está no campo entra junto ao guardar');
    await tocar(t, find.text('Guardar 2 na despensa'));
    expect(api.ultima('alimentos'), {
      'chuchu': {'tem': true, 'fora': false},
      'pinhao': {'tem': true, 'fora': false, 'nome': 'Pinhão', 'grupo': 'novo'},
    });
    await tocar(t, find.text('Desfazer'));
    expect(c.read(casaProvider).valueOrNull!.lista.containsKey('pinhao'), isFalse);
    await sumirAviso(t);
  });

  testWidgets('recomeçar a receita do primeiro passo', (t) async {
    final c = await abrirComida(t, pronta());
    c.read(cozinhaProvider.notifier).abrir('Sopa de legumes');
    c.read(cozinhaProvider.notifier).mudar(c.read(cozinhaProvider).copia(passo: 2));
    await ir(t, c, TelaComida.ingredientes);
    await tocar(t, find.text('Começar do primeiro passo'));
    expect(find.text('Passo 1 de 4'), findsOneWidget);
  });

  testWidgets('lista do mercado: quantidade pela casa, comprei e a conta às claras', (t) async {
    final api = pronta(mais: {
      'batata': {'tem': false, 'em': diaTexto(), 'ritmo': {'quanto': 2000, 'de': '2026-11-01', 'ate': '2026-11-21', 'dias': 20, 'por_dia': 100, 'certo': false}},
    });
    final c = await abrirComida(t, api);
    await ir(t, c, TelaComida.mercado);
    expect(find.text('1,5 kg'), findsOneWidget);
    await tocar(t, find.text('30 dias'));
    expect(find.text('2 kg'), findsOneWidget, reason: 'batata estraga em 20 dias');
    await tocar(t, find.text('Como você sabe?'));
    expect(find.textContaining('compraram 2 kg de batata'), findsOneWidget);
    await tocar(t, find.text('Dura menos'));
    expect(((api.ultima('alimentos') as Map)['batata'] as Map)['por_dia'], 125);
    await sumirAviso(t);
    await tocar(t, find.text('Mudar as quantidades'));
    await tocar(t, find.byTooltip('Mais Batata'));
    expect(find.textContaining('Você mudou.'), findsOneWidget);
    await tocar(t, find.text('Pronto'));
    await tocar(t, find.text('Comprei'));
    expect(((api.ultima('alimentos') as Map)['batata'] as Map)['tem'], isTrue);
    expect(find.text('Não falta nada. Está tudo em casa.'), findsOneWidget);
    await sumirAviso(t);
  });

  testWidgets('a raposa lê a tela, explica de outro jeito e só fala sozinha para quem quis', (t) async {
    final voz = VozFalsa(), c = await abrirComida(t, pronta(), mais: [midiaTreinoProvider.overrideWithValue(voz)]);
    await ir(t, c, TelaComida.casaTem);
    expect(voz.ditos, isEmpty);
    await tocar(t, find.text('Ouvir'));
    expect(voz.ditos.single, contains('Toque em um grupo'));
    await tocar(t, find.text('Explicar melhor'));
    expect(find.textContaining('separados em grupos'), findsOneWidget);
    await ir(t, c, TelaComida.comoAjudo);
    await tocar(t, find.text('Falar em voz alta'));
    expect(c.read(minhaComidaProvider)!.ajuda('voz'), isTrue);
    voz.ditos.clear();
    await ir(t, c, TelaComida.tipoComida);
    expect(voz.ditos.single, contains('Como você quer comer'));
  });

  testWidgets('tempo do fogão avisa e some sozinho', (t) async {
    final c = await abrirComida(t, pronta());
    c.read(cozinhaProvider.notifier).abrir('Pão com ovo e queijo');
    c.read(cozinhaProvider.notifier).mudar(c.read(cozinhaProvider).copia(passo: 2));
    await ir(t, c, TelaComida.cozinhar);
    await tocar(t, find.text('Marcar o tempo: 1 minuto'));
    expect(find.text('Falta este tempo:'), findsOneWidget);
    await t.pump(const Duration(seconds: 61));
    await assentar(t);
    expect(find.textContaining('Acabou o tempo do passo 3'), findsOneWidget);
    expect(c.read(cozinhaProvider).tempoAte, isNull);
    await sumirAviso(t);
  });
}
