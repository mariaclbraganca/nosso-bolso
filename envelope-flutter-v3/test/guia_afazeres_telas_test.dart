import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:nosso_bolso_v3/core/providers/afazeres_provider.dart';
import 'package:nosso_bolso_v3/core/providers/cuidar_provider.dart';
import 'package:nosso_bolso_v3/core/providers/guia_provider.dart';
import 'package:nosso_bolso_v3/core/providers/relogio_provider.dart';
import 'package:nosso_bolso_v3/core/providers/seu_dia_provider.dart' show contasDoMesTodasProvider;
import 'package:nosso_bolso_v3/screens/afazeres/afazeres_tela.dart';
import 'package:nosso_bolso_v3/screens/afazeres/vespera_tela.dart';
import 'package:nosso_bolso_v3/screens/guia/afazeres_guia.dart';
import 'package:nosso_bolso_v3/screens/guia/dia_inteiro.dart';
import 'package:nosso_bolso_v3/screens/guia/guia_tela.dart';
import 'apoio_afazeres.dart';
import 'apoio_jejum.dart';

const fora = {'pronta': true, 'fora': true, 'sem': 1, 'sab': 1, 'materias': ['ing']};
const servicos = {'pronta': true, 'servicos': true, 'trabalhos': ['fora'], 'cachorros': true, 'almoco': 'todos'};
final seg = DateTime(2030, 5, 20);

Future<(ProviderContainer, ApiFalsa)> abrir(WidgetTester t, {int h = 18, int m = 50, Map<String, dynamic> r = fora, Map<String, dynamic>? guia, Widget tela = const GuiaTela(), double largura = 390, double texto = 1, bool trava = false}) async {
  final a = (trava ? Travada.new : ApiFalsa.new)(p: {'rotina': r}, d: [{'data': '2030-05-20', 'guia': guia ?? {'fim': {'chegou': 'fez', 'mexer': 'fez', 'banho': 'fez'}}}])
    ..afazeresTem = casaInventada([
      item('Levar o lixo', dia: '2030-05-20'), item('Regar as plantas', dia: '2030-05-20', imp: true),
      item('Comprar ração', dia: '2030-05-20', quem: ['u1', 'u2'], ok: ['u2']), item('Buscar os óculos', dia: '2030-05-21'),
    ]);
  final c = await abrirJejum(t, a, tela: tela, largura: largura, texto: texto, mais: [
    relogioProvider.overrideWith((_) => DateTime(2030, 5, 20, h, m)),
    hojeProvider.overrideWithValue(seg),
    contasDoMesTodasProvider.overrideWithValue(const []),
  ]);
  await assentar(t);
  return (c, a);
}

/// O envio do afazer só termina quando o teste manda.
class Travada extends ApiFalsa {
  Travada({super.p, super.d});
  final solta = Completer<void>();
  @override
  Future<void> mudarAfazer(String k, Map<String, dynamic> e) => solta.future;
}

String? agora(ProviderContainer c) => c.read(guiaProvider)!.agora?.titulo;
Map fim(ApiFalsa a) => (((a.ultima('dia') as (String, Map<String, dynamic>)).$2['guia'] as Map)['fim'] as Map?) ?? const {};
Afazer acha(ProviderContainer c, String s) => c.read(afazeresProvider).value!.acha(chave(s))!;

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));

  testWidgets('"Fiz" no guia dá baixa na lista; desfazer volta os dois', (t) async {
    final (c, a) = await abrir(t);
    expect(agora(c), 'Regar as plantas');
    for (final s in ['Dos seus afazeres', 'Guardei 20 minutos', 'Trocar por outro afazer', 'Fica para amanhã']) {
      expect(find.text(s), findsOneWidget, reason: s);
    }
    await tocar(t, find.text('Fiz'));
    expect(acha(c, 'Regar as plantas').feito, isTrue);
    expect(fim(a)['af-banho'], 'fez');
    expect(agora(c), isNot('Comprar ração'));
    await tocar(t, find.text('Desfazer'));
    expect(acha(c, 'Regar as plantas').aberto, isTrue);
    expect(fim(a).containsKey('af-banho'), isFalse);
    expect(agora(c), 'Regar as plantas');
    await t.pump(const Duration(seconds: 7));
  });

  testWidgets('trocar, adiar e deixar para amanhã', (t) async {
    final (c, a) = await abrir(t);
    await tocar(t, find.text('Trocar por outro afazer'));
    expect(agora(c), 'Levar o lixo');
    await t.pump(const Duration(seconds: 7));
    await assentar(t);
    await tocar(t, find.text('Fica para amanhã'));
    expect(acha(c, 'Levar o lixo').dia, DateTime(2030, 5, 21));
    expect(fim(a)['af-banho'], 'nao');
    await tocar(t, find.text('Desfazer'));
    expect(acha(c, 'Levar o lixo').dia, seg);
    await t.pump(const Duration(seconds: 7));
    await assentar(t);
    await tocar(t, find.text('Não consigo começar'));
    expect(find.text('5 minutos'), findsOneWidget);
    await t.pump(const Duration(seconds: 7));
  });

  testWidgets('baixa na lista: o guia já sabe, e a lista diz a hora', (t) async {
    final (c, _) = await abrir(t, tela: const AfazeresTela());
    expect(find.textContaining('No seu guia: Regar as plantas, '), findsOneWidget);
    await tocar(t, find.byKey(ValueKey('bola-${chave('Regar as plantas')}')));
    expect(c.read(guiaProvider)!.passos.where((p) => p.titulo == 'Regar as plantas'), isEmpty);
    await t.pump(const Duration(seconds: 7));
  });

  testWidgets('dia inteiro mostra os afazeres, o que sobrou e o que já foi', (t) async {
    final (c, _) = await abrir(t, tela: const DiaInteiro());
    expect(find.text('Dos seus afazeres'), findsNWidgets(2));
    expect(find.text('Na lista, se der'), findsOneWidget);
    await tocar(t, find.textContaining('  Regar as plantas'));
    expect(acha(c, 'Regar as plantas').feito, isTrue);
    expect(find.text('Afazeres feitos hoje'), findsOneWidget);
    await t.pump(const Duration(seconds: 7));
  });

  testWidgets('a noite pergunta do amanhã e guarda no dia certo', (t) async {
    final (c, a) = await abrir(t, h: 22, m: 32);
    expect(agora(c), 'Tirar da cabeça');
    expect(c.read(vesperaNoGuiaProvider), isTrue);
    await tocar(t, find.text('Anotar o dia de amanhã'));
    expect(find.textContaining('Amanhã o guia encaixa'), findsOneWidget);
    expect(find.text('Buscar os óculos'), findsOneWidget);
    await t.enterText(find.byType(TextField), 'Pagar o pão\nLigar para a vó');
    await assentar(t);
    await tocar(t, find.text('Guardar 2 afazeres'));
    expect([for (final x in a.ultima('afazeres') as List) (x as Map)['dia']], ['2030-05-21', '2030-05-21']);
    await t.pump(const Duration(seconds: 7));
    await assentar(t);
    await tocar(t, find.text('Pronto por hoje'));
    expect(fim(a)['cabeca'], 'fez');
    await t.pump(const Duration(seconds: 7));
  });

  testWidgets('a noite termina mesmo quando a hora virou com a tela aberta', (t) async {
    final (c, a) = await abrir(t, h: 22, m: 55);
    await tocar(t, find.text('Anotar o dia de amanhã'));
    c.read(relogioProvider.notifier).state = DateTime(2030, 5, 20, 23, 1);
    await assentar(t);
    expect(agora(c), 'Luz baixa');
    await tocar(t, find.text('Pronto por hoje'));
    expect(t.takeException(), isNull);
    expect(fim(a)['cabeca'], 'fez');
    await t.pump(const Duration(seconds: 7));
  });

  testWidgets('não guardou o afazer: só ele volta, o resto do dia fica', (t) async {
    final (c, a) = await abrir(t, trava: true);
    await tocar(t, find.text('Fiz'));
    expect(fim(a)['af-banho'], 'fez');
    final d = c.read(guiaProvider)!.d;
    await c.read(cuidarProvider.notifier).guardarDia(seg, {'guia': d.terminar('jantar', 'fez').m});
    await assentar(t);
    (a as Travada).solta.completeError(Exception('sem internet'));
    await assentar(t);
    expect(fim(a)['jantar'], 'fez');
    expect(fim(a).containsKey('af-banho'), isFalse);
    expect(acha(c, 'Regar as plantas').aberto, isTrue);
    await t.pump(const Duration(seconds: 7));
  });

  testWidgets('desligar deixa o guia como era e o aviso das 20h volta', (t) async {
    final (c, _) = await abrir(t, tela: const AfazeresNoGuiaTela());
    await tocar(t, find.text('Não, só na lista'));
    expect(c.read(guiaProvider)!.passos.where((p) => p.afazer.isNotEmpty), isEmpty);
    expect(c.read(vesperaNoGuiaProvider), isFalse);
    expect(find.text('A pergunta sobre amanhã vem às 20h.'), findsOneWidget);
  });

  testWidgets('aviso da noite explica que agora é um só', (t) async {
    await abrir(t, tela: const AvisoDaNoite());
    expect(find.text('Às 20 horas'), findsNothing);
    expect(find.text('Mudar no Meu guia'), findsOneWidget);
  });

  testWidgets('serviço na hora e dia leve', (t) async {
    final (c, _) = await abrir(t, r: servicos, h: 12, m: 40, guia: {'servico': 'fora', 'ini': 840, 'ate': 1080, 'fim': {'como': 'fez', 'bom': 'fez'}});
    expect(find.text('Serviço das 14h às 18h'), findsOneWidget);
    await tocar(t, find.text('Hoje estou com muito cansaço'));
    expect(c.read(guiaProvider)!.passos.where((p) => p.afazer.isNotEmpty).length, 1);
    expect(find.textContaining('Só um afazer, o mais importante.'), findsOneWidget);
    await t.pump(const Duration(seconds: 7));
  });

  testWidgets('cabe em tela estreita com letra grande', (t) async {
    for (final w in const [GuiaTela(), DiaInteiro(), AfazeresNoGuiaTela()]) {
      await abrir(t, tela: w, largura: 320, texto: 2);
      expect(t.takeException(), isNull, reason: '$w');
    }
  });
}
