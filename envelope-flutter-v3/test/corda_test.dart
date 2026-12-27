import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/core/cuidar/exercicio/corda.dart';
import 'package:nosso_bolso_v3/core/cuidar/exercicio/perfil_treino.dart';
import 'package:nosso_bolso_v3/core/cuidar/exercicio/semana_treino.dart';
import 'package:nosso_bolso_v3/core/services/midia_treino.dart';
import 'package:nosso_bolso_v3/screens/cuidar/exercicios/corda/aprender_corda.dart';
import 'package:nosso_bolso_v3/screens/cuidar/exercicios/corda/cena_corda.dart';
import 'package:nosso_bolso_v3/screens/cuidar/exercicios/corda/corda_tela.dart';
import 'package:nosso_bolso_v3/screens/cuidar/exercicios/corda/mapa_corda.dart';
import 'apoio_fotos.dart';
import 'apoio_treino.dart';

Map<String, dynamic> _corda([int est = 0, Map<String, dynamic> mais = const {}]) => treinando(ex: {'corda': {'est': est, ...mais}});

Future<MidiaFalsa> _abrir(WidgetTester t, ApiFalsa a, Widget tela, {double largura = 390, double texto = 1}) async {
  final midia = MidiaFalsa();
  await abrirJejum(t, a, tela: tela, largura: largura, texto: texto, mais: [midiaTreinoProvider.overrideWithValue(midia)]);
  return midia;
}

Future<void> _passar(WidgetTester t, int s) async {
  for (var i = 0; i < s; i++) {
    await t.pump(const Duration(seconds: 1));
  }
}

Map<String, dynamic> _guardado(ApiFalsa a) => ((a.ultima('perfil') as Map)['exercicios'] as Map)['corda'] as Map<String, dynamic>;

void main() {
  test('o jogo: aquece, alterna pulo e descanso, solta; só pulo dá estrela', () {
    final j = JogoCorda(nivel: 0, rodadas: 3);
    expect([for (final x in j.trechos) x.fase.name], ['aquece', 'pula', 'descansa', 'pula', 'descansa', 'pula', 'solta']);
    expect(j.total, 40 + 3 * 15 + 2 * 45 + 30);
    expect([j.estrelas(40), j.estrelas(44), j.estrelas(45), j.estrelas(55), j.estrelas(99), j.estrelas(j.total), j.estrelas(9999)], [0, 0, 1, 3, 3, 9, 9]);
    expect(j.em(40).trecho.fase, FaseCorda.pula);
    expect(j.em(40).falta, 15);
    for (final (p, d) in niveisDaCorda) {
      expect(p <= 40 && d >= 20, true);
    }
  });

  test('a viagem: a primeira vez já chega a um lugar novo, e nada volta', () {
    expect(lugarCom(JogoCorda(nivel: 0, rodadas: 3).estrelas(999)), 1);
    expect([lugarCom(0), lugarCom(8), lugarCom(23), lugarCom(400), lugarCom(9999)], [0, 1, 1, 9, 9]);
    expect([caminhoAte(0), caminhoAte(4), caminhoAte(500)], [0, .5, 1]);
    for (var i = 1; i < lugaresDaCorda.length; i++) {
      expect(lugaresDaCorda[i].estrelas > lugaresDaCorda[i - 1].estrelas, true);
    }
    expect(Corda.de({'est': 10, 'cor': 7}).cor, 1); // só usa cor já ganha
    expect([Corda.de(null).rodadas, Corda.de({'rod': 99}).rodadas, Corda.de({'dias': 9}).dias, Corda.de({'niv': 50}).nivel], [3, 3, 3, 4]);
    expect([proximoNivel(0, 'pesado'), proximoNivel(1, 'leve'), proximoNivel(4, 'leve'), proximoNivel(2, 'medida')], [0, 2, 4, 2]);
  });

  test('sem impacto para dor ou passo leve; a semana conta dias, não vezes', () {
    final ok = PerfilTreino(respostas: const {'saude': ['nenhum']});
    expect(cordaSemPulo(ok, const DiaTreino()), false);
    expect(cordaSemPulo(ok, const DiaTreino(dorHoje: ['joelhos'])), true);
    expect(cordaSemPulo(PerfilTreino(respostas: const {'saude': ['pref']}), const DiaTreino()), true);
    final q = DateTime(2026, 5, 7, 10); // quinta
    TreinoFeito f(int d, [String p = 'corda']) => TreinoFeito(DateTime(2026, 5, d), {'p': p, 'min': 4});
    expect(diasPulados([f(3), f(4), f(4), f(6), f(6, 'yoga')], q), 2);
    expect([pulouOntem([f(6)], q), pulouOntem([f(5)], q), f(6).treino], [true, false, true]);
  });

  testWidgets('joga até o fim: fala cada parte, guarda estrelas, lugar novo e nível', (t) async {
    final a = ApiFalsa(p: _corda());
    final midia = await _abrir(t, a, const CordaTela());
    expect(find.textContaining('Bora viajar'), findsOneWidget);
    await tocar(t, find.text('Começar'));
    expect(midia.acesa, true);
    expect(find.text('Aquecer'), findsOneWidget);
    await _passar(t, 40);
    expect(find.text('Pule!'), findsOneWidget);
    expect(find.text('Rodada 1 de 3'), findsOneWidget);
    await _passar(t, 200);
    expect(midia.falas, containsAll([falaAquecer, ...falasPulando, falaDescansar, falaSoltar, 'Cinco segundos']));
    expect(find.text('+9 estrelas'), findsOneWidget);
    expect(find.text('Lugar novo: Copa da árvore'), findsOneWidget);
    expect(_guardado(a)['est'], 9);
    final treino = (((a.ultima('dia') as (String, Object?)).$2 as Map)['treinos'] as List).single as Map;
    expect([treino['p'], treino['min'], treino['parou']], ['corda', 3, false]);
    await tocar(t, find.text('Usar esta corda'));
    expect(_guardado(a)['cor'], 1);
    await tocar(t, find.text('Foi leve'));
    expect([_guardado(a)['niv'], _guardado(a)['est']], [1, 9]);
    await tocar(t, find.text('Foi pesado')); // mudou de ideia: conta do começo
    expect(_guardado(a)['niv'], 0);
    expect(midia.acesa, false);
    await fechar(t);
  });

  testWidgets('pausa segura o tempo; parar cedo guarda o que fez; sem pular nada, não anota', (t) async {
    final a = ApiFalsa(p: _corda());
    await _abrir(t, a, const CordaTela());
    await tocar(t, find.text('Começar'));
    await _passar(t, 47);
    await tocar(t, find.text('Pausar'));
    await _passar(t, 30);
    await tocar(t, find.text('Terminar agora'));
    expect(find.text('+1 estrela'), findsOneWidget);
    expect(_guardado(a)['est'], 1);
    await fechar(t);

    final b = ApiFalsa(p: _corda());
    await _abrir(t, b, const CordaTela());
    await tocar(t, find.text('Começar'));
    await _passar(t, 5);
    await tocar(t, find.bySemanticsLabel('Voltar'));
    expect(find.text('Ficou para depois'), findsOneWidget);
    expect(b.nomes.where((x) => x == 'dia'), isEmpty);
    await fechar(t);
  });

  testWidgets('meta, mapa e aprender', (t) async {
    final a = ApiFalsa(p: _corda(30));
    await _abrir(t, a, const CordaTela());
    await tocar(t, find.text('3 dias'));
    expect(_guardado(a), {'est': 30, 'dias': 3});
    expect(find.text('0 de 3 nesta semana'), findsOneWidget);
    await tocar(t, find.text('Ver o mapa e trocar a corda'));
    expect(find.text('Você está aqui'), findsOneWidget);
    await tocar(t, find.text('Copa da árvore'));
    expect(_guardado(a)['cor'], 1);
    await fechar(t);
    await _abrir(t, a, const AprenderCorda());
    for (var i = 0; i < 4; i++) {
      await tocar(t, find.text('Já consegui. Próximo'));
    }
    expect(find.text('Quero jogar'), findsOneWidget);
    await fechar(t);
  });

  testWidgets('cuidado de saúde: não abre; dor no joelho: sem pular', (t) async {
    await _abrir(t, ApiFalsa(p: treinando(entrevista: {'saude': ['cor']})), const CordaTela());
    expect(find.text('Começar'), findsNothing);
    await fechar(t);
    await _abrir(t, ApiFalsa(p: treinando(entrevista: {'dores': ['joelhos']})), const CordaTela());
    expect(find.textContaining('sem pular'), findsOneWidget);
    await tocar(t, find.text('Começar'));
    await _passar(t, 41);
    expect(find.text(falaSemPulo), findsOneWidget);
    expect(t.widget<CenaCorda>(find.byType(CenaCorda)).gesto, GestoCorda.marcha);
    await fechar(t);
  });

  for (final (nome, l, x) in const [('normal', 390.0, 1.0), ('pequeno', 320.0, 1.6)]) {
    testWidgets('cabe em celular $nome', (t) async {
      if (pastaFotos.isNotEmpty) await t.runAsync(carregarLetras);
      Future<void> f(String k) async {
        expect(t.takeException(), isNull, reason: k);
        await foto(t, 'c_${nome}_$k');
      }
      await _abrir(t, ApiFalsa(p: _corda(236, {'cor': 7})), const CordaTela(), largura: l, texto: x);
      t.view.physicalSize = Size(l, 1500);
      await assentar(t);
      await f('1antes');
      await tocar(t, find.text('Começar'));
      await _passar(t, 47);
      await t.pump(const Duration(milliseconds: 130));
      await f('2pula');
      await tocar(t, find.text('Terminar agora'));
      await f('3fim');
      await fechar(t);
      await _abrir(t, ApiFalsa(p: _corda(130)), const MapaCorda(), largura: l, texto: x);
      t.view.physicalSize = Size(l, 1500);
      await assentar(t);
      await f('4mapa');
      await fechar(t);
      await _abrir(t, ApiFalsa(p: _corda()), const AprenderCorda(), largura: l, texto: x);
      await f('5aprender');
      await fechar(t);
    });
  }

  testWidgets('os dez lugares, para olhar', (t) async {
    await t.pumpWidget(MaterialApp(home: Scaffold(body: GridView.count(crossAxisCount: 5, childAspectRatio: 1.05, children: [for (var i = 0; i < 10; i++) Padding(padding: const EdgeInsets.all(4), child: CenaCorda(lugar: i, cor: i, gesto: GestoCorda.pula, altura: 260))]))));
    t.view.physicalSize = const Size(1500, 640);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pump();
    for (final ms in [90, 230, 200]) {
      await t.pump(Duration(milliseconds: ms));
      await foto(t, 'lugares_$ms');
    }
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  }, skip: pastaFotos.isEmpty);
}
