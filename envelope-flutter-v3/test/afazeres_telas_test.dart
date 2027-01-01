import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/core/cuidar/horarios.dart';
import 'package:nosso_bolso_v3/core/providers/afazeres_provider.dart';
import 'package:nosso_bolso_v3/screens/afazeres/afazeres_tela.dart';
import 'package:nosso_bolso_v3/screens/afazeres/inicio_afazeres.dart';
import 'apoio_afazeres.dart';
import 'apoio_jejum.dart';

final hoje = soDia(DateTime.now());
String d(int n) => chaveDia(somaDias(hoje, n));
Finder bola(String t) => find.byKey(ValueKey('bola-${chave(t)}'));
const inicio = Scaffold(body: SingleChildScrollView(child: AfazeresInicio()));

ApiFalsa api(List<Map<String, dynamic>> itens, {List<String> antes = const []}) => ApiFalsa()..afazeresTem = casaInventada(itens, antes: antes);

void main() {
  Future<void> escrever(WidgetTester t, Finder f, String s) async {
    await t.ensureVisible(f);
    await t.enterText(f, s);
    await assentar(t);
  }

  testWidgets('a lista fica à vista, com baixa em cada um e desfazer', (t) async {
    final a = api([item('Regar as plantas', dia: d(0), imp: true), item('Levar o lixo', dia: d(0)), item('Óculos', dia: d(1)), item('Fotos')]);
    final c = await abrirJejum(t, a, tela: const AfazeresTela());
    for (final s in ['Primeiro isto', 'Depois, se der', 'Amanhã', 'Sem data', 'Regar as plantas', 'Levar o lixo']) {
      expect(find.text(s), findsOneWidget, reason: s);
    }
    await tocar(t, bola('Levar o lixo'));
    expect(a.chamadas.last.$1, 'afazer');
    expect((a.chamadas.last.$2 as (String, Map)).$2['st'], 'f');
    expect(find.text('Feito hoje'), findsOneWidget);
    expect(find.text('Feito! Sua sequência tem 1 dia.'), findsOneWidget);
    await t.tap(find.text('Desfazer'));
    await assentar(t);
    expect((a.chamadas.last.$2 as (String, Map)).$2['st'], 'a');
    expect(c.read(afazeresProvider).value!.sequencia, 0);
  });

  testWidgets('anota para hoje com um toque; vários com alguém da casa', (t) async {
    final a = api([]);
    await abrirJejum(t, a, tela: const AfazeresTela());
    await escrever(t, find.byType(TextField), 'Comprar pão');
    await tocar(t, find.text('Anotar'));
    final um = (a.chamadas.last.$2 as List).single as Map;
    expect((um['texto'], um['dia'], um['imp']), ('Comprar pão', d(0), false));
    expect(um['quem'], ['u1']);
    expect(find.text('Comprar pão'), findsOneWidget);

    await t.pump(const Duration(seconds: 7)); // o aviso de baixo some
    await assentar(t);
    await tocar(t, find.text('Inserir vários, ou chamar alguém'));
    await escrever(t, find.byType(TextField).last, '- Arroz\n- Feijão\n[ ] Café\nSabão');
    await tocar(t, find.text('Léo'));
    await tocar(t, find.text('Sim, vem primeiro'));
    expect(find.textContaining('Um entra em'), findsOneWidget);
    await tocar(t, find.text('Guardar 4 afazeres'));
    final l = (a.chamadas.last.$2 as List).cast<Map>();
    expect([for (final x in l) x['texto']], ['Arroz', 'Feijão', 'Café', 'Sabão']);
    expect([for (final x in l) x['imp']], [true, true, true, false]);
    expect(l.first['quem'], ['u1', 'u2']);
    expect(find.text('4 afazeres anotados. Léo vai receber o convite.'), findsOneWidget);
    await t.tap(find.text('Desfazer'));
    await assentar(t);
    expect(find.text('Arroz'), findsNothing);
    expect(find.text('Comprar pão'), findsOneWidget);
  });

  testWidgets('opções: adiar, mudar, deixar pra lá e apagar', (t) async {
    final a = api([item('Regar', dia: d(0)), item('Varrer', dia: d(0)), item('Pintar', dia: d(0))]);
    await abrirJejum(t, a, tela: const AfazeresTela());
    await tocar(t, find.text('Regar'));
    await tocar(t, find.text('Fica para outro dia'));
    await tocar(t, find.text('Amanhã'));
    expect((a.chamadas.last.$2 as (String, Map)).$2['dia'], d(1));
    expect(find.text('Afazeres'), findsOneWidget);
    await tocar(t, find.text('Varrer'));
    await tocar(t, find.text('Mudar'));
    await escrever(t, find.byType(TextField).last, 'Varrer a sala');
    await tocar(t, find.text('Guardar a mudança'));
    expect(((a.chamadas.last.$2 as List).single as Map)['chave'], chave('Varrer'));
    expect(find.text('Varrer a sala'), findsWidgets);
    await tocar(t, find.text('Apagar'));
    expect((a.chamadas.last.$2 as (String, Map)).$2['st'], 'x');
    expect(find.text('Varrer a sala'), findsNothing);
    await tocar(t, find.text('Pintar'));
    await tocar(t, find.text('Deixei pra lá'));
    await tocar(t, find.text('Calendário'));
    await t.pump(const Duration(seconds: 7)); // o aviso de baixo some
    await assentar(t);
    await tocar(t, find.text('Ver o que deixei pra lá'));
    expect(find.text('Pintar'), findsOneWidget);
  });

  testWidgets('convites agrupados: tudo de uma vez ou um por um', (t) async {
    final a = api([item('Garagem', dia: d(1), de: 'u2', quem: ['u2', 'u1']), item('Quintal', dia: d(2), de: 'u2', quem: ['u2', 'u1', 'u3'])]);
    final c = await abrirJejum(t, a, tela: inicio);
    expect(find.text('Léo chamou você para 2 coisas'), findsOneWidget);
    await tocar(t, find.text('Escolher uma por uma'));
    await tocar(t, find.text('Desta vez não posso'));
    expect(a.chamadas.last, ('respostaAfazer', (chave('Garagem'), false)));
    await t.tap(find.text('Desfazer'));
    await assentar(t);
    expect(a.chamadas.last, ('respostaAfazer', (chave('Garagem'), null)));
    await tocar(t, find.text('Conte comigo'));
    expect(c.read(afazeresProvider).value!.abertos, hasLength(1));
  });

  testWidgets('quem já aceitou e desistiu volta a participar ao desfazer', (t) async {
    final a = api([item('Garagem', dia: d(0), de: 'u2', quem: ['u2', 'u1'], ok: ['u1'])]);
    final c = await abrirJejum(t, a, tela: const AfazeresTela());
    await tocar(t, find.text('Garagem'));
    await tocar(t, find.text('Não vou poder participar'));
    expect(c.read(afazeresProvider).value!.abertos, isEmpty);
    await t.tap(find.text('Desfazer'));
    await assentar(t);
    expect(a.chamadas.last, ('respostaAfazer', (chave('Garagem'), true)));
    expect(c.read(afazeresProvider).value!.abertos, hasLength(1));
  });

  testWidgets('o que ficou de antes: um por vez, com a data em que foi feito', (t) async {
    final a = api([item('Estante', dia: d(-2)), item('Gaveta', dia: d(-1))]);
    await abrirJejum(t, a, tela: inicio);
    await tocar(t, find.text('Ficaram 2 coisas de antes'));
    expect(find.text('Estante'), findsOneWidget);
    expect(find.text('Gaveta'), findsNothing);
    await tocar(t, find.text('Já tinha feito'));
    expect((a.chamadas.last.$2 as (String, Map)).$2['em'], d(-2));
    await tocar(t, find.text('Fazer hoje'));
    expect((a.chamadas.last.$2 as (String, Map)).$2['dia'], d(0));
    expect(find.text('Ver a minha lista'), findsOneWidget);
  });
}
