import 'package:flutter/widgets.dart' show Size, SizedBox;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/core/cuidar/exames.dart';
import 'package:nosso_bolso_v3/core/providers/cozinha_provider.dart';
import 'package:nosso_bolso_v3/core/cuidar/plano_alimentar/perguntas.dart';
import 'package:nosso_bolso_v3/core/providers/plano_alimentar_provider.dart';
import 'package:nosso_bolso_v3/screens/cuidar/alimentacao/navegacao.dart';
import 'package:nosso_bolso_v3/screens/cuidar/alimentacao/plano/navegar_plano.dart';
import 'apoio_comida.dart';
import 'apoio_fotos.dart';

void _encher(ProviderContainer c) {
  c.read(linhaPlanoProvider.notifier).state = 'almoco-arroz';
  c.read(pratoProvider.notifier).state = const Prato(qual: 'Almoço', itens: {'arroz': 4, 'feijao': 1.5, 'iogurte': 1}, quem: 'dois', com: ['u2']);
  c.read(receitaAbertaProvider.notifier).state = 'rec-omelete';
  c.read(semQualProvider.notifier).state = 'tomate';
  final z = c.read(cozinhaProvider.notifier)..abrir('Carne de panela com batata e cenoura');
  z.mudar(c.read(cozinhaProvider).copia(pessoas: 3, passo: 1, separados: ['cebola'], sem: ['alho'], escritos: ['tomate', 'Pinhão']));
  c.read(marcadorProvider.notifier).state = 'ferr';
  c.read(coletaProvider.notifier).state = DateTime(2026, 12, 10);
  c.read(exameLidoProvider.notifier).state =
      ExameLido(DateTime(2026, 6, 10), {'ferr': const Resultado(18, de: 30, ate: 300), 'crea': const Resultado(.8, de: .6, ate: 1.1)}, duvidas: {'crea'});
}

/// Fotos das telas (só com FOTOS definido) e, sempre, a garantia de que nada
/// estoura em celular pequeno com letra grande.
void main() {
  ApiFalsa api({bool respondeu = true, bool exames = true}) {
    final a = ApiFalsa(p: respondeu ? respondido(comida: {'metas': {'ferr': {'de': 50, 'ate': 100}}, 'kcal': true, 'evita': ['leite']}, an: {'peso': 68, 'nao': ['aveia'], 'sin': ['cansaco'], 'rem': ['metf']}) : {}, d: [
      {'data': diaTexto(), 'agua_ml': 800, 'refeicoes': [refeicao('Café da manhã', 'Pão com ovo e café', {'pao': 1, 'ovos': 1, 'cafe': 1}, h: '07:20')], 'treinos': [{'forca': true}]},
      {'data': diaTexto(1), 'refeicoes': [refeicao('Almoço', 'Arroz e feijão', {'arroz': 4, 'feijao': 1, 'fruta': 1}, quem: 'dois')]},
    ])
      ..casaTem = casaCheia(tem: ['ovos', 'arroz', 'feijao', 'legumes', 'fruta'])
      ..recs = [omelete(), {...omelete(), 'chave': 'rec-frango', 'nome': 'Frango com mandioca', 'ingredientes': '500 g de frango\n4 pedaços de mandioca', 'nota': ''}];
    a.casaTem['restricoes'] = [{'nome': 'Caio', 'evita': ['ovo']}];
    if (respondeu) a.p['plano'] = planoRespondido();
    if (exames) a.exs = [exameJunho, exameDezembro];
    return a;
  }

  final telas = [
    for (final x in TelaComida.values)
      if (x != TelaComida.lendo && x != TelaComida.exameLendo) x,
  ];
  for (final (nome, largura, texto) in const [('normal', 390.0, 1.0), ('pequeno', 320.0, 1.5)]) {
    for (final x in telas) {
      testWidgets('${x.name} cabe ($nome)', (t) async {
        final c = await abrirComida(t, api(), largura: largura, texto: texto);
        _encher(c);
        c.read(telaComidaProvider.notifier).state = x;
        await assentar(t);
        expect(t.takeException(), isNull);
      });
    }
    for (final q in perguntasPlano) {
      testWidgets('plano: ${q.chave} cabe ($nome)', (t) async {
        final c = await abrirComida(t, api(), largura: largura, texto: texto);
        c.read(perguntaPlanoProvider.notifier).state = (chave: q.chave, volta: null);
        c.read(telaComidaProvider.notifier).state = TelaComida.planoPergunta;
        await assentar(t);
        expect(t.takeException(), isNull);
        expect(find.textContaining(q.titulo), findsWidgets);
      });
    }
    for (var n = 0; n < 10; n++) {
      testWidgets('pergunta ${n + 1} cabe ($nome)', (t) async {
        final c = await abrirComida(t, api(respondeu: false), largura: largura, texto: texto);
        c.read(perguntaProvider.notifier).state = (n: n, so: false, fim: false);
        await assentar(t);
        expect(t.takeException(), isNull);
        expect(find.text('${n + 1} de 10'), findsOneWidget);
      });
    }
  }

  testWidgets('fotos da alimentação', (t) async {
    await t.runAsync(carregarLetras);
    var c = await abrirComida(t, api());
    t.view.physicalSize = const Size(390, 5200);
    for (final x in telas) {
      _encher(c);
      c.read(telaComidaProvider.notifier).state = x;
      await assentar(t);
      await foto(t, 't${x.index.toString().padLeft(2, '0')}-${x.name}');
    }
    t.view.physicalSize = const Size(390, 1300);
    for (final k in ['obj', 'cond', 'quais', 'marroz', 'livre']) {
      c.read(perguntaPlanoProvider.notifier).state = (chave: k, volta: null);
      c.read(telaComidaProvider.notifier).state = TelaComida.planoPergunta;
      await assentar(t);
      await foto(t, 'q-$k');
    }
    await t.pumpWidget(const SizedBox());
    c = await abrirComida(t, api(respondeu: false));
    t.view.physicalSize = const Size(390, 1100);
    for (var n = 0; n < 10; n++) {
      c.read(perguntaProvider.notifier).state = (n: n, so: false, fim: false);
      await assentar(t);
      await foto(t, 'p$n');
    }
  }, skip: pastaFotos.isEmpty);
}
