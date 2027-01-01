import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/core/cuidar/horarios.dart';
import 'package:nosso_bolso_v3/core/providers/afazeres_provider.dart';
import 'package:nosso_bolso_v3/screens/afazeres/afazeres_tela.dart';
import 'package:nosso_bolso_v3/screens/afazeres/cores.dart';
import 'package:nosso_bolso_v3/screens/afazeres/inicio_afazeres.dart';
import 'package:nosso_bolso_v3/screens/afazeres/vespera_tela.dart';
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

  testWidgets('calendário por mês, semana e dia; descanso não cobra', (t) async {
    final a = api([item('Louça', st: 'f', em: d(0)), item('Cama', st: 'f', em: d(0)), item('Feira', st: 'f', em: d(0))], antes: ['2020-01-01', '2020-01-02']);
    await abrirJejum(t, a, tela: const AfazeresTela());
    await tocar(t, find.text('Calendário'));
    expect(find.text('3 dias'), findsWidgets);
    expect(find.text('Hoje: 3 coisas feitas'), findsOneWidget);
    expect(find.textContaining('1 dia com algo feito, 3 coisas no mês'), findsOneWidget);
    await tocar(t, find.text('Dia'));
    await tocar(t, find.byTooltip('Anterior'));
    expect(find.text('Dia de descanso. Ele também faz parte.'), findsOneWidget);
    await tocar(t, find.text('Voltar para hoje'));
    await tocar(t, find.text('Semana'));
    expect(find.text('3 coisas feitas nesta semana.'), findsOneWidget);
    expect(find.text('8 de 25 coisas feitas'), findsOneWidget);
  });

  testWidgets('chegar a um marco tem comemoração e leva ao calendário', (t) async {
    final a = api([item('Louça', dia: d(0))], antes: ['2020-01-01', '2020-01-02']);
    await abrirJejum(t, a, tela: inicio);
    await tocar(t, bola('Louça'));
    expect(find.text('3 dias!'), findsOneWidget);
    await tocar(t, find.text('Ver no calendário'));
    expect(find.text('na sua sequência'), findsOneWidget);
  });

  testWidgets('a cor escolhida fica guardada e pinta a tela', (t) async {
    final a = api([item('Louça', dia: d(0))]);
    final c = await abrirJejum(t, a, tela: const AfazeresTela());
    await tocar(t, find.text('Cores'));
    await tocar(t, find.text('Rosa'));
    await tocar(t, find.text('Pronto'));
    expect(c.read(corAfazeresProvider), 'rosa');
    expect(t.widget<Scaffold>(find.byType(Scaffold).last).backgroundColor, const Color(0xFFFDF3F7));
  });

  testWidgets('à noite anota o dia seguinte', (t) async {
    final a = api([]);
    final c = await abrirJejum(t, a, tela: const VesperaTela());
    await escrever(t, find.byType(TextField), 'Ração\nRemédio do cachorro');
    await tocar(t, find.text('Guardar 2 afazeres'));
    expect([for (final x in a.chamadas.last.$2 as List) (x as Map)['dia']], [d(1), d(1)]);
    expect(find.text('Já está anotado'), findsOneWidget);
    expect(c.read(vesperaProvider), 20);
  });

  testWidgets('o aviso da noite muda de hora ou sai', (t) async {
    final c = await abrirJejum(t, api([]), tela: const AfazeresTela());
    await tocar(t, find.text('Aviso da noite'));
    await tocar(t, find.text('Às 21 horas'));
    expect(c.read(vesperaProvider), 21);
    await tocar(t, find.text('Sem aviso'));
    expect(c.read(vesperaProvider), 0);
  });

  testWidgets('servidor recusou: volta como estava', (t) async {
    final a = api([item('Louça', dia: d(0))]);
    final c = await abrirJejum(t, a, tela: const AfazeresTela());
    a.semInternet = true;
    await tocar(t, bola('Louça'));
    expect(c.read(afazeresProvider).value!.abertos, hasLength(1));
    expect(find.textContaining('Feito!'), findsNothing);
    await t.pump(const Duration(seconds: 5)); // o aviso do topo some
  });

  for (final (l, e) in [(360.0, 1.0), (360.0, 2.0), (1000.0, 1.0)]) {
    testWidgets('cabe em $l com letra $e', (t) async {
      final itens = [
        item('Um afazer com um nome bem comprido para ver se cabe', dia: d(0), imp: true, quem: ['u1', 'u2', 'u3']), item('Antes', dia: d(-1)), item('Feito', dia: d(0), st: 'f', em: d(0)),
        item('Sexta', dia: d(4)), item('Garagem', dia: d(1), de: 'u2', quem: ['u2', 'u1']), item('Quintal', dia: d(1), de: 'u2', quem: ['u2', 'u1']),
      ];
      await abrirJejum(t, api(itens), tela: inicio, largura: l, texto: e);
      await tocar(t, find.text('Abrir a lista e o calendário'));
      await tocar(t, find.text('Calendário'));
      await tocar(t, find.text('Semana'));
      await tocar(t, find.text('Lista'));
      await tocar(t, find.text('Inserir vários, ou chamar alguém'));
      await tocar(t, find.text('Outro dia'));
      await tocar(t, find.byTooltip('Voltar'));
      await tocar(t, find.text('Sexta'));
      await tocar(t, find.byTooltip('Voltar'));
      await tocar(t, find.text('Decidir uma por vez'));
      expect(t.takeException(), isNull);
    });
  }
}
