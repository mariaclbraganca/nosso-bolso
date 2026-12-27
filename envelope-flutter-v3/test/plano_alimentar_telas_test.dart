import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/core/providers/plano_alimentar_provider.dart';
import 'package:nosso_bolso_v3/screens/cuidar/alimentacao/navegacao.dart';
import 'package:nosso_bolso_v3/screens/cuidar/alimentacao/plano/navegar_plano.dart';
import 'apoio_comida.dart';

void main() {
  Future<(ApiFalsa, ProviderContainer)> abrir(WidgetTester t, TelaComida tela, {Map<String, dynamic>? plano, Map<String, dynamic> an = const {}, Map<String, dynamic> comida = const {}}) async {
    final api = ApiFalsa(p: {...respondido(an: {'peso': 75, ...an}, comida: comida), if (plano != null) 'plano': plano})..casaTem = casaCheia();
    final c = await abrirComida(t, api);
    c.read(telaComidaProvider.notifier).state = tela;
    await assentar(t);
    return (api, c);
  }

  Map guardado(ApiFalsa a) => (a.ultima('perfil') as Map)['plano'] as Map;
  Map<String, dynamic> semRemedio([Map<String, dynamic> r = const {}]) => planoRespondido({'cond': ['nada'], 'rem': ['nada'], 'quais': null, ...r});

  testWidgets('começa pelo Meu, confere o corpo, responde e continua depois de parar', (t) async {
    final (api, c) = await abrir(t, TelaComida.meu, an: {'cond': ['pressao']});
    await tocar(t, find.text('Meu plano alimentar'));
    await tocar(t, find.text('Começar'));
    expect(find.text('75'), findsOneWidget);
    await tocar(t, find.text('Está certo, continuar'));
    expect(find.textContaining('O que você quer melhorar primeiro?'), findsWidgets);
    expect(guardado(api)['r'], {'obj': 'energia', 'dia': 'sentado', 'cond': ['pressao']});
    await tocar(t, find.text('Ganhar força'));
    expect(find.textContaining('Qual conta eu uso'), findsWidgets);
    expect((guardado(api)['r'] as Map)['obj'], 'forca');
    await tocar(t, find.text('Parar e continuar outro dia'));
    c.read(telaComidaProvider.notifier).state = TelaComida.semana;
    await assentar(t);
    await tocar(t, find.text('Meu plano alimentar'));
    await tocar(t, find.textContaining('Continuar ('));
    expect(find.textContaining('Qual conta eu uso'), findsWidgets);
  });

  testWidgets('sem peso não deixa seguir', (t) async {
    await abrir(t, TelaComida.planoSei, an: {'peso': null});
    await tocar(t, find.text('Está certo, continuar'));
    expect(find.textContaining('Preciso dos três'), findsOneWidget);
  });

  testWidgets('última pergunta abre o plano, com refeições, medidas e trocas', (t) async {
    final (api, c) = await abrir(t, TelaComida.hoje, plano: semRemedio()..['fim'] = false);
    c.read(perguntaPlanoProvider.notifier).state = (chave: 'livre', volta: null);
    c.read(telaComidaProvider.notifier).state = TelaComida.planoPergunta;
    await assentar(t);
    await t.enterText(find.byType(TextField), 'Almoço tarde');
    await tocar(t, find.text('Continuar'));
    expect(guardado(api)['fim'], true);
    expect((guardado(api)['r'] as Map)['livre'], 'Almoço tarde');
    for (final x in ['Café da manhã', 'Almoço', 'Jantar', 'Orientações', 'Proposta para o profissional avaliar']) {
      expect(find.text(x), findsWidgets, reason: x);
    }
    final arroz = c.read(meuPlanoProvider)!.dia.linha('almoco-arroz')!;
    c.read(linhaPlanoProvider.notifier).state = arroz.id;
    c.read(telaComidaProvider.notifier).state = TelaComida.planoTroca;
    await assentar(t);
    await tocar(t, find.textContaining('Macarrão'));
    expect(guardado(api)['trocas'], {'almoco-arroz': 'macarrao'});
    expect(c.read(telaComidaProvider), TelaComida.plano);
    await tocar(t, find.text('Desfazer'));
    expect(guardado(api)['trocas'], isEmpty);
  });

  testWidgets('sair no meio da escrita não perde o texto', (t) async {
    final (api, c) = await abrir(t, TelaComida.hoje, plano: semRemedio());
    c.read(perguntaPlanoProvider.notifier).state = (chave: 'livre', volta: null);
    c.read(telaComidaProvider.notifier).state = TelaComida.planoPergunta;
    await assentar(t);
    await t.enterText(find.byType(TextField), 'Não gosto de coentro');
    c.read(telaComidaProvider.notifier).state = TelaComida.semana;
    await assentar(t);
    expect((guardado(api)['r'] as Map)['livre'], 'Não gosto de coentro');
  });

  testWidgets('remédio parecido pergunta antes de seguir', (t) async {
    final (api, c) = await abrir(t, TelaComida.hoje, plano: semRemedio({'rem': ['outro']}));
    c.read(perguntaPlanoProvider.notifier).state = (chave: 'quais', volta: TelaComida.plano);
    c.read(telaComidaProvider.notifier).state = TelaComida.planoPergunta;
    await assentar(t);
    await t.enterText(find.byType(TextField), 'zollpidem e bromazepan');
    await tocar(t, find.text('Pronto, voltar'));
    expect(find.text('Você quis dizer Bromazepam?'), findsOneWidget);
    await tocar(t, find.text('Sim, é Bromazepam'));
    await tocar(t, find.text('Só às vezes').last);
    expect((guardado(api)['r'] as Map)['quais'], [{'n': 'Zolpidem', 'c': 'sono', 'f': ''}, {'n': 'Bromazepam', 'c': 'sono', 'f': 'as'}]);
    await tocar(t, find.text('Pronto, voltar'));
    expect(c.read(telaComidaProvider), TelaComida.plano);
    expect(find.textContaining('Confirmar com o médico: Zolpidem e Bromazepam'), findsOneWidget);
  });

  testWidgets('doença séria: rascunho sem quantidade e sem troca', (t) async {
    final (_, c) = await abrir(t, TelaComida.plano, plano: semRemedio({'cond': ['rim']}));
    expect(find.text('Não siga este rascunho ainda'), findsOneWidget);
    expect(find.text('quantidade: o profissional preenche'), findsWidgets);
    expect(find.text('Trocar'), findsNothing);
    expect(find.textContaining(' g)'), findsNothing);
    c.read(linhaPlanoProvider.notifier).state = 'almoco-arroz';
    c.read(telaComidaProvider.notifier).state = TelaComida.planoTroca;
    await assentar(t);
    expect(find.text('Não siga este rascunho ainda'), findsOneWidget);
  });

  testWidgets('pulou a saúde: não monta, e o botão leva à pergunta', (t) async {
    await abrir(t, TelaComida.plano, plano: semRemedio({'cond': null}));
    expect(find.text('Falta uma resposta importante'), findsOneWidget);
    await tocar(t, find.text('Responder agora'));
    expect(find.textContaining('Algum médico já disse'), findsWidgets);
    await tocar(t, find.text('Nenhum destes'));
    await tocar(t, find.text('Pronto, voltar'));
    expect(find.text('Proposta para o profissional avaliar'), findsOneWidget);
  });

  testWidgets('quem sofre com números não vê gramas nem peso', (t) async {
    final (_, c) = await abrir(t, TelaComida.plano, plano: semRemedio(), comida: {'trava': true});
    expect(find.textContaining(' g)'), findsNothing);
    c.read(telaComidaProvider.notifier).state = TelaComida.planoFolha;
    await assentar(t);
    expect(find.textContaining('75 kg'), findsNothing);
    expect(find.textContaining('kcal'), findsNothing);
  });

  testWidgets('apagar as respostas dá para desfazer', (t) async {
    final (api, _) = await abrir(t, TelaComida.planoInicio, plano: semRemedio());
    await tocar(t, find.text('Apagar e começar de novo'));
    expect(guardado(api)['r'], isEmpty);
    await tocar(t, find.text('Desfazer'));
    expect((guardado(api)['r'] as Map)['obj'], 'energia');
  });
}
