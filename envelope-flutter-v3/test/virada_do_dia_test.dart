import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/core/cuidar/horarios.dart';
import 'package:nosso_bolso_v3/core/providers/comida_provider.dart';
import 'package:nosso_bolso_v3/core/providers/mente_provider.dart';
import 'package:nosso_bolso_v3/core/providers/relogio_provider.dart';
import 'package:nosso_bolso_v3/core/providers/treino_provider.dart';
import 'package:nosso_bolso_v3/screens/cuidar/alimentacao/navegacao.dart';
import 'apoio_comida.dart';

/// O app fica aberto de um dia para o outro. O teste adianta só o relógio do
/// app: para a tela já é amanhã, e gravar continua usando a data do aparelho.
void main() {
  final almoco = refeicao('Almoço', 'Arroz', {'arroz': 4});
  ApiFalsa api({List<Map<String, dynamic>> ontem = const []}) => ApiFalsa(p: respondido(), d: [
        {'data': diaTexto(1), 'refeicoes': ontem},
        {
          'data': diaTexto(),
          'refeicoes': [almoco],
          'treinos': [
            {'p': 'yoga', 'y': '', 't': 'Yoga', 'min': 10, 'forca': false, 'gosto': '', 'parou': false},
          ],
        },
      ])
        ..casaTem = casaCheia();
  void virarODia(ProviderContainer c) => c.read(relogioProvider.notifier).state = somaDias(DateTime.now(), 1);
  (String, List) guardado(ApiFalsa a) {
    final (dia, campos) = a.ultima('dia') as (String, Map);
    return (dia, campos['refeicoes'] as List);
  }

  testWidgets('virou o dia com o app aberto: a refeição de ontem sai da tela', (t) async {
    final c = await abrirComida(t, api());
    expect(find.text('12:00'), findsOneWidget);
    virarODia(c);
    await assentar(t);
    expect(c.read(minhaComidaProvider)!.hoje, isEmpty);
    expect(find.text('12:00'), findsNothing);
  });

  testWidgets('guardar usa a lista do dia gravado, não a da tela', (t) async {
    final a = api(), c = await abrirComida(t, a);
    virarODia(c);
    c.read(pratoProvider.notifier).state = const Prato(qual: 'Jantar', itens: {'feijao': 1});
    c.read(telaComidaProvider.notifier).state = TelaComida.prato;
    await assentar(t);
    await tocar(t, find.text('Guardar'));
    final (dia, lista) = guardado(a);
    expect(dia, diaTexto());
    expect([for (final r in lista) (r as Map)['q']], ['Almoço', 'Jantar']);
  });

  testWidgets('corrigir e apagar mexem só no dia da refeição aberta', (t) async {
    final a = api(ontem: [refeicao('Jantar', 'Feijão', {'feijao': 1})]), c = await abrirComida(t, a);
    void abrir() {
      c.read(pratoProvider.notifier).state = Prato(qual: 'Jantar', itens: const {'feijao': 2}, indice: 0, dia: somaDias(DateTime.now(), -1));
      c.read(telaComidaProvider.notifier).state = TelaComida.prato;
    }

    abrir();
    await assentar(t);
    await tocar(t, find.text('Guardar'));
    var (dia, lista) = guardado(a);
    expect(dia, diaTexto(1));
    expect([for (final r in lista) (r as Map)['g']], [{'feijao': 200}]);

    abrir();
    await assentar(t);
    await tocar(t, find.text('Apagar esta refeição'));
    await tocar(t, find.text('Apagar'));
    (dia, lista) = guardado(a);
    expect(dia, diaTexto(1));
    expect(lista, isEmpty);
    expect(c.read(minhaComidaProvider)!.hoje.length, 1, reason: 'o almoço de hoje continua');
  });

  testWidgets('Exercícios e Mente também viram o dia', (t) async {
    final c = await abrirComida(t, api());
    expect(c.read(meuTreinoProvider)!.deHoje.length, 1);
    virarODia(c);
    await assentar(t);
    expect(c.read(meuTreinoProvider)!.deHoje, isEmpty);
    expect(chaveDia(c.read(menteProvider).hoje), diaTexto(-1));
  });
}
