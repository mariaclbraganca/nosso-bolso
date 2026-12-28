import 'package:flutter/widgets.dart' show EditableText;
import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/core/cuidar/exercicio/perguntas.dart';
import 'package:nosso_bolso_v3/core/providers/treino_provider.dart';
import 'package:nosso_bolso_v3/screens/cuidar/exercicios/navegacao.dart';
import 'apoio_treino.dart';

Future<void> toque(WidgetTester t, String texto) async {
  final f = find.text(texto).hitTestable().evaluate().isEmpty ? find.text(texto).first : find.text(texto).hitTestable().first;
  await t.ensureVisible(f);
  await t.pump(const Duration(milliseconds: 300));
  await t.tap(f);
  await t.pump();
  await t.pump(const Duration(milliseconds: 400));
}

Map<String, dynamic> ultimoDia(ApiFalsa a) => (a.ultima('dia')! as (String, Map<String, dynamic>)).$2;
Map<String, dynamic> perfilMandado(ApiFalsa a, String s) => {
      for (final c in a.chamadas) if (c.$1 == 'perfil') ...?((c.$2 as Map)[s] as Map?)?.cast<String, dynamic>(),
    };

void main() {
  testWidgets('primeira vez: entrevista inteira, começo e primeiro treino', (t) async {
    final a = ApiFalsa(), m = MidiaFalsa();
    final c = await abrirTreino(t, a, midia: m);
    expect(find.text('Hoje'), findsNothing);
    await toque(t, 'Vamos conversar');
    for (final p in perguntasTreino) {
      expect(find.text(p.titulo), findsOneWidget);
      switch (p.tipo) {
        case TipoPergunta.corpo:
          await toque(t, 'Joelhos');
          expect(find.textContaining('Vou proteger: joelhos'), findsOneWidget);
          await toque(t, 'Continuar');
        case TipoPergunta.mente:
          await toque(t, 'Pular');
        case TipoPergunta.respira:
          await toque(t, 'Começar');
          for (var i = 0; i < 41; i++) {
            await t.pump(const Duration(seconds: 1));
          }
          expect(m.falas, containsAll(['Puxe o ar', 'Solte devagar']));
          await toque(t, 'Senti diferença');
          await toque(t, 'Continuar');
        case TipoPergunta.opcoes:
          await toque(t, p.id == 'saude' ? 'Nenhum' : p.opcoes.values.first.$1);
          await toque(t, 'Continuar');
      }
    }
    expect(find.text('Foi isso que entendi'), findsOneWidget);
    expect(perfilMandado(a, 'entrevista')['dores'], ['joelhos']);
    await toque(t, 'É isso mesmo');
    await toque(t, 'Deixar para outro dia');
    expect(find.text('Seu combinado'), findsOneWidget);
    expect(perfilMandado(a, 'exercicios')['ok'], isNull);
    await toque(t, 'Fazer 5 minutos agora');
    expect(perfilMandado(a, 'exercicios')['ok'], true);
    expect(c.read(telaTreinoProvider), TelaTreino.treino);
    expect(find.text('Encerrar'), findsOneWidget);
    expect(c.read(andamentoProvider)!.passos, isNotEmpty);
    expect(m.acesa, isTrue);
    await fechar(t);
    expect(m.acesa, isFalse);
  });

  testWidgets('treino: conta sozinho, guarda antes de perguntar e ajusta depois', (t) async {
    final a = ApiFalsa(p: treinando()), m = MidiaFalsa();
    final c = await abrirTreino(t, a, midia: m);
    expect(find.textContaining('Lembrei do seu motivo'), findsOneWidget);
    await toque(t, 'Bem');
    expect(ultimoDia(a)['chegada'], {'como': 'bem', 'dor': []});
    await toque(t, 'Trocar a prática');
    await toque(t, 'Força de corpo todo');
    expect(find.text('Foi você quem escolheu.'), findsOneWidget);
    await toque(t, 'Começar');
    expect(m.tocando, 'calistenia');
    for (var i = 0; i < 900 && c.read(telaTreinoProvider) == TelaTreino.treino; i++) {
      await t.pump(const Duration(milliseconds: 500));
    }
    expect(find.text('E agora, como você está?'), findsOneWidget);
    final f = (ultimoDia(a)['treinos'] as List).single as Map;
    expect((f['p'], f['forca'], f['parou'], f['como']), ('forca', true, false, null));
    expect(f['min'], inInclusiveRange(4, 7));
    expect(m.falas, containsAll(['Vamos', '1', '8']));
    await toque(t, 'Melhor');
    expect(find.text('Cuidado de hoje feito'), findsOneWidget);
    final g = (ultimoDia(a)['treinos'] as List).single as Map;
    expect((g['como'], g.containsKey('res')), ('melhor', false));
    expect((perfilMandado(a, 'exercicios')['ad'] as Map)['n'], 1);
    await fechar(t);
  });

  testWidgets('dor no treino: protege a parte, troca o movimento e segue', (t) async {
    final a = ApiFalsa(p: treinando());
    final c = await abrirTreino(t, a);
    await toque(t, 'Bem');
    await toque(t, 'Trocar a prática');
    await toque(t, 'Força de corpo todo');
    await toque(t, 'Começar');
    await toque(t, 'Terminei');
    final antes = c.read(andamentoProvider)!.atual.mov;
    await toque(t, 'Senti dor');
    await toque(t, 'Dor');
    expect(find.text('Onde doeu?'), findsOneWidget);
    await toque(t, 'Joelhos');
    expect(find.textContaining('saiu de hoje'), findsOneWidget);
    expect(perfilMandado(a, 'exercicios')['protege'], ['joelhos']);
    await toque(t, 'Parar por hoje');
    expect(antes, isNotEmpty);
    expect((ultimoDia(a)['treinos'] as List).single['parou'], true);
    await fechar(t);
  });

  testWidgets('sair no meio pergunta; continuar segue de onde estava', (t) async {
    final c = await abrirTreino(t, ApiFalsa(p: treinando()));
    await toque(t, 'Bem');
    await toque(t, 'Começar');
    await toque(t, 'Encerrar');
    expect(find.text('Encerrar por hoje?'), findsOneWidget);
    final s = c.read(andamentoProvider)!.segundos;
    await t.pump(const Duration(seconds: 10));
    expect(c.read(andamentoProvider)!.segundos, s);
    await toque(t, 'Continuar treinando');
    await t.pump(const Duration(seconds: 3));
    expect(c.read(andamentoProvider)!.segundos, greaterThan(s));
    await toque(t, 'Encerrar');
    await toque(t, 'Guardar e encerrar');
    expect(c.read(telaTreinoProvider), TelaTreino.hoje);
    await fechar(t);
  });

  testWidgets('caso de saúde: só respiração até a pessoa dizer que falou com o médico', (t) async {
    final a = ApiFalsa(p: treinando(entrevista: {'saude': ['cor']}));
    final c = await abrirTreino(t, a);
    await toque(t, 'Bem');
    expect(find.text('Respiração para acalmar'), findsOneWidget);
    await toque(t, 'Trocar a prática');
    expect(find.text('Depois de falar com um médico'), findsWidgets);
    await toque(t, 'Fechar');
    await toque(t, 'Sobre mim');
    await toque(t, 'Já falei com um médico');
    await toque(t, 'Sim, já conversei e posso treinar');
    expect(perfilMandado(a, 'entrevista')['medico_treino'], true);
    expect(c.read(meuTreinoProvider)!.perfil.alerta, isFalse);
    await fechar(t);
  });

  testWidgets('desmarcar o caso de saúde vale: o aviso do médico some', (t) async {
    final a = ApiFalsa(p: treinando(entrevista: {'saude': ['peito']}));
    final c = await abrirTreino(t, a);
    expect(c.read(meuTreinoProvider)!.perfil.alerta, isTrue);
    c.read(telaTreinoProvider.notifier).state = TelaTreino.entendi;
    await assentar(t);
    expect(find.text('Você marcou: dor ou aperto no peito.'), findsOneWidget);
    await toque(t, 'Mudar esta resposta');
    await toque(t, 'Dor ou aperto no peito');
    await toque(t, 'Guardar');
    expect(perfilMandado(a, 'entrevista')['saude'], isNull);
    expect(c.read(meuTreinoProvider)!.perfil.alerta, isFalse);
    c.read(telaTreinoProvider.notifier).state = TelaTreino.entendi;
    await assentar(t);
    expect(find.text('Um cuidado antes'), findsNothing);
    await fechar(t);
  });

  testWidgets('quem já foi ao médico diz isso na própria conferência', (t) async {
    final a = ApiFalsa(p: treinando(entrevista: {'saude': ['peito']}));
    final c = await abrirTreino(t, a);
    c.read(telaTreinoProvider.notifier).state = TelaTreino.entendi;
    await assentar(t);
    await toque(t, 'Já falei com um médico');
    await toque(t, 'Sim, já conversei e posso treinar');
    expect(find.text('Um cuidado antes'), findsNothing);
    await fechar(t);
  });

  testWidgets('duas semanas sem ânimo: a Sweet pergunta e guarda que já perguntou', (t) async {
    final a = ApiFalsa(p: treinando(semanas: 3), d: [for (var i = 0; i < 14; i++) {'data': diaTexto(i), 'chegada': {'como': 'animo'}}]);
    await abrirTreino(t, a);
    expect(find.text('Posso falar uma coisa com você?'), findsOneWidget);
    await toque(t, 'Estou bem, foi só uma fase');
    expect(perfilMandado(a, 'exercicios')['dificil_em'], diaTexto());
    expect(find.text('Posso falar uma coisa com você?'), findsNothing);
    await fechar(t);
  });

  testWidgets('aula do Ultrax: fala, mostra e termina perguntando', (t) async {
    final a = ApiFalsa(p: treinando()), m = MidiaFalsa();
    final c = await abrirTreino(t, a, midia: m);
    c.read(aulaUltraxProvider.notifier).state = (mov: 'agacha', volta: TelaTreino.trilhas);
    c.read(telaTreinoProvider.notifier).state = TelaTreino.ultrax;
    await t.pump();
    expect(find.text('Agachamento'), findsOneWidget);
    await toque(t, 'Começar a aula');
    for (var i = 0; i < 1500 && find.text('Como foi?').evaluate().isEmpty; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('Como foi?'), findsOneWidget);
    expect(m.falas.length, greaterThan(15));
    await toque(t, 'Consegui bem');
    expect(perfilMandado(a, 'exercicios')['sabe'], {'agacha': 'facil'});
    await toque(t, 'Voltar');
    expect(c.read(telaTreinoProvider), TelaTreino.trilhas);
    await fechar(t);
  });

  testWidgets('retrato do mês: medida errada avisa, certa entra na evolução', (t) async {
    final a = ApiFalsa(p: treinando(semanas: 5, ex: {'quer': {'med': true}}));
    final c = await abrirTreino(t, a);
    c.read(telaTreinoProvider.notifier).state = TelaTreino.evolucao;
    await t.pump();
    await toque(t, 'Fazer agora');
    await toque(t, 'Quase nunca');
    await toque(t, 'Continuar');
    await toque(t, 'Mais fácil');
    await toque(t, 'Continuar');
    final campo = find.byType(EditableText);
    await t.enterText(campo.first, '9');
    await toque(t, 'Guardar retrato');
    expect(find.textContaining('Confira: o valor costuma ficar'), findsOneWidget);
    await t.enterText(campo.first, '93,5');
    await toque(t, 'Guardar retrato');
    final l = perfilMandado(a, 'exercicios')['retr'] as List;
    expect(l.last['med'], {'cintura': 93.5});
    expect(l.last['v'], {'escada': 0});
    expect(find.text('Suas medidas'), findsOneWidget);
    await fechar(t);
  });

  testWidgets('dor marcada separa as aulas que usam aquela parte, e a pessoa decide', (t) async {
    final c = await abrirTreino(t, ApiFalsa(p: treinando(entrevista: {'dores': ['joelhos']})));
    c.read(telaTreinoProvider.notifier).state = TelaTreino.aulas;
    await t.pump();
    expect(find.text('Assistir'), findsNothing);
    expect(find.text('Usam partes que doem em você'), findsOneWidget);
    await tocar(t, find.text('Escolher').first);
    expect(find.text('Usa joelhos. Você me contou que dói aí.'), findsOneWidget);
    await tocar(t, find.text('Escolher outro'));
    expect(c.read(telaTreinoProvider), TelaTreino.aulas);
    await fechar(t);
  });
}
