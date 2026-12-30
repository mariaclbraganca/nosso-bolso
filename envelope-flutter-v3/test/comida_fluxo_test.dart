import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/core/cuidar/alimentos.dart';
import 'package:nosso_bolso_v3/core/providers/casa_provider.dart';
import 'package:nosso_bolso_v3/core/providers/comida_provider.dart';
import 'package:nosso_bolso_v3/screens/cuidar/alimentacao/navegacao.dart';
import 'apoio_comida.dart';

void main() {
  ApiFalsa pronta({Map<String, dynamic>? p, List<Map<String, dynamic>> refeicoes = const []}) =>
      ApiFalsa(p: p ?? respondido(), d: [{'data': diaTexto(), 'refeicoes': refeicoes}])..casaTem = casaCheia();
  List refeicoesMandadas(ApiFalsa a) => ((a.ultima('dia') as (String, Map)).$2)['refeicoes'] as List;

  testWidgets('primeira vez começa nas perguntas; "Depois" libera e guarda onde parou', (t) async {
    final api = ApiFalsa(p: {'entrevista': {'saude': ['nenhum']}})..casaTem = casaCheia();
    final c = await abrirComida(t, api);
    expect(find.text('O que você quer com a comida?'), findsOneWidget);
    await tocar(t, find.text('Ter mais energia'));
    expect(find.text('Sobre o seu corpo'), findsOneWidget);
    await tocar(t, find.text('Depois'));
    expect(c.read(minhaComidaProvider)!.eu.feita, isTrue);
    expect(c.read(minhaComidaProvider)!.eu.meio, 1);
    await tocar(t, find.text('Continuar de onde parou'));
    expect(find.text('Sobre o seu corpo'), findsOneWidget);
  });

  testWidgets('falar monta o prato, guarda e pergunta o que acabou', (t) async {
    final api = pronta(), a = AparelhoFalso(fala: 'arroz, feijão e 2 ovos');
    final c = await abrirComida(t, api, aparelho: a);
    await tocar(t, find.text('Registrar'));
    await tocar(t, find.text('Falar'));
    expect(c.read(pratoProvider)!.itens.keys, containsAll(['arroz', 'feijao', 'ovos']));
    await tocar(t, find.text('Guardar'));
    expect((refeicoesMandadas(api).single as Map)['i'], {'arroz': 4.0, 'feijao': 1.0, 'ovos': 2.0});
    expect(find.text('Acabou algum destes?'), findsOneWidget);
    await tocar(t, find.text('Ovos'));
    expect(api.ultima('alimentos'), {'ovos': {'tem': false}});
    expect(c.read(casaProvider).valueOrNull!.faltando, ['ovos']);
  });

  testWidgets('escrever algo que o app não conhece não perde o texto', (t) async {
    await abrirComida(t, pronta());
    await tocar(t, find.text('Registrar'));
    await tocar(t, find.text('Escrever'));
    await t.enterText(find.byType(TextField), 'xilofone');
    await tocar(t, find.text('Continuar'));
    expect(find.textContaining('Não reconheci'), findsOneWidget);
    expect(find.text('xilofone'), findsOneWidget);
  });

  testWidgets('foto: a IA achou, a pessoa confere; a foto some se não quis guardar', (t) async {
    final api = pronta()..foto = {'leu': true, 'itens': {'arroz': 4, 'frango': 1}}, a = AparelhoFalso();
    final c = await abrirComida(t, api, aparelho: a);
    await tocar(t, find.text('Registrar'));
    await tocar(t, find.text('Fotografar o prato ou o cupom'));
    await tocar(t, find.text('Abrir a câmera'));
    await assentar(t);
    expect(c.read(telaComidaProvider), TelaComida.prato);
    expect(c.read(pratoProvider)!.itens, {'arroz': 4.0, 'frango': 1.0});
    await tocar(t, find.text('Guardar'));
    expect((refeicoesMandadas(api).single as Map).containsKey('foto'), isFalse);
    expect(a.apagadas, contains('C:/nao/existe.jpg'));
  });

  testWidgets('foto: se a IA falhar, dá para montar na mão', (t) async {
    final c = await abrirComida(t, pronta());
    await tocar(t, find.text('Registrar'));
    await tocar(t, find.text('Fotografar o prato ou o cupom'));
    await tocar(t, find.text('Escolher uma foto'));
    await assentar(t);
    expect(find.textContaining('Não consegui ler a foto'), findsOneWidget);
    await tocar(t, find.text('Montar tocando nos alimentos'));
    await tocar(t, find.text('+ Arroz'));
    expect(c.read(pratoProvider)!.itens.keys, ['arroz']);
  });

  testWidgets('comer em jejum pergunta antes, encerra e guarda as horas', (t) async {
    final api = pronta();
    final c = await abrirComida(t, api, linhas: [linha('a', DateTime.now().subtract(const Duration(hours: 13)), null)]);
    c.read(pratoProvider.notifier).state = const Prato(qual: 'Almoço', itens: {'arroz': 4});
    c.read(telaComidaProvider.notifier).state = TelaComida.prato;
    await assentar(t);
    await tocar(t, find.text('Guardar'));
    expect(find.text('Você está em jejum'), findsOneWidget);
    expect(api.nomes, isNot(contains('dia')));
    await tocar(t, find.text('Voltar'));
    expect(api.nomes, isNot(contains('encerrar')));
    await tocar(t, find.text('Guardar'));
    await tocar(t, find.text('Encerrar e guardar'));
    expect(api.nomes, containsAll(['encerrar', 'dia']));
  });

  testWidgets('comi junto: convida só quem foi escolhido e sem a foto', (t) async {
    final api = pronta();
    final c = await abrirComida(t, api);
    c.read(pratoProvider.notifier).state = const Prato(qual: 'Almoço', itens: {'arroz': 4});
    c.read(telaComidaProvider.notifier).state = TelaComida.prato;
    await assentar(t);
    await tocar(t, find.text('Mais uma pessoa'));
    await tocar(t, find.text('Bia'));
    await tocar(t, find.text('Guardar'));
    final m = api.ultima('mesa') as Map;
    expect(m['para'], ['u2']);
    expect((m['refeicao'] as Map).containsKey('foto'), isFalse);
  });

  testWidgets('convite de outra pessoa: aceitar entra no meu dia', (t) async {
    final api = pronta();
    api.casaTem = {...casaCheia(), 'mesa': [
      {'id': 'c1', 'de': 'Bia', 'data': diaTexto(), 'refeicao': refeicao('Almoço', 'Arroz', {'arroz': 4})},
    ]};
    await abrirComida(t, api);
    await tocar(t, find.text('Comi também'));
    expect(api.ultima('responder'), 'c1');
    expect((refeicoesMandadas(api).single as Map)['i'], {'arroz': 4.0});
    expect(find.text('Comi também'), findsNothing);
  });

  testWidgets('corrigir e apagar uma refeição', (t) async {
    final api = pronta(refeicoes: [refeicao('Almoço', 'Arroz', {'arroz': 4}), {'q': 'Jantar', 't': 'Algo leve', 'h': '20:00'}]);
    final c = await abrirComida(t, api);
    await tocar(t, find.text('Arroz'));
    await tocar(t, find.byTooltip('Mais Arroz'));
    await tocar(t, find.text('Guardar'));
    expect(refeicoesMandadas(api).length, 2, reason: 'corrigir não cria outra nem perde a antiga');
    expect((refeicoesMandadas(api).first as Map)['g'], {'arroz': 105});
    c.read(pratoProvider.notifier).state = const Prato(qual: 'Almoço', itens: {'arroz': 4}, indice: 0);
    c.read(telaComidaProvider.notifier).state = TelaComida.prato;
    await assentar(t);
    await tocar(t, find.text('Apagar esta refeição'));
    await tocar(t, find.text('Apagar'));
    expect([for (final r in refeicoesMandadas(api)) (r as Map)['q']], ['Jantar']);
  });

  testWidgets('o peso da balança é escrito no número e guardado exato', (t) async {
    final api = pronta(refeicoes: []);
    final c = await abrirComida(t, api);
    c.read(pratoProvider.notifier).state = const Prato(qual: 'Almoço', itens: {'arroz': 4});
    c.read(telaComidaProvider.notifier).state = TelaComida.prato;
    await assentar(t);
    expect(find.text('Mais ou menos 4 colheres'), findsOneWidget);
    await tocar(t, find.text('100 g'));
    await t.enterText(find.byType(TextField), '9000');
    await tocar(t, find.text('Usar este peso'));
    expect(find.textContaining('Confira o número'), findsOneWidget);
    await t.enterText(find.byType(TextField), '137');
    await tocar(t, find.text('Usar este peso'));
    expect(find.text('137 g'), findsOneWidget);
    await tocar(t, find.text('Guardar'));
    final r = refeicoesMandadas(api).last as Map;
    expect(r['g'], {'arroz': 137});
    expect(r['i'], {'arroz': 5.5}, reason: 'o celular que não atualizou ainda lê');
  });

  testWidgets('quem sofre com números não vê gramas', (t) async {
    final api = pronta(p: respondido(an: const {'idade': 15}));
    final c = await abrirComida(t, api);
    c.read(pratoProvider.notifier).state = const Prato(qual: 'Almoço', itens: {'arroz': 4});
    c.read(telaComidaProvider.notifier).state = TelaComida.prato;
    await assentar(t);
    expect(find.text('4 colheres'), findsOneWidget);
    expect(find.textContaining(RegExp(r'\d g\b')), findsNothing);
  });

  testWidgets('restrição aparece no prato; calorias só para quem pediu e pode', (t) async {
    for (final (comida, an, ve) in [
      ({'evita': ['ovo']}, <String, dynamic>{}, false),
      ({'evita': ['ovo'], 'kcal': true}, <String, dynamic>{}, true),
      ({'evita': ['ovo'], 'kcal': true}, <String, dynamic>{'idade': 15}, false),
    ]) {
      final c = await abrirComida(t, pronta(p: respondido(comida: comida, an: an)));
      c.read(pratoProvider.notifier).state = const Prato(qual: 'Almoço', itens: {'ovos': 2});
      c.read(telaComidaProvider.notifier).state = TelaComida.prato;
      await assentar(t);
      expect(find.text('Atenção: tem ovo'), findsOneWidget);
      expect(find.textContaining('calorias'), ve ? findsOneWidget : findsNothing);
      await t.pumpWidget(const SizedBox());
    }
  });

  testWidgets('despensa: marca, e desfaz se o servidor recusar', (t) async {
    final api = pronta();
    final c = await abrirComida(t, api);
    await tocar(t, find.text('Despensa'));
    await tocar(t, find.text('Ver o que tem em casa'));
    await tocar(t, find.text('Carnes e ovos'));
    await tocar(t, find.text('Ovos'));
    expect(api.ultima('alimentos'), {'ovos': {'tem': false}});
    expect(find.text('1 para comprar'), findsOneWidget);
    await t.pump(const Duration(seconds: 6));
    await assentar(t);
    await tocar(t, find.text('Arroz e grãos'));
    api.semInternet = true;
    await tocar(t, find.text('Arroz'));
    expect(c.read(casaProvider).valueOrNull!.tem('arroz'), isTrue, reason: 'não guardou, então volta');
    await t.pump(const Duration(seconds: 5)); // o aviso do topo some
  });

  testWidgets('exame em PDF: lê no celular, confere e guarda sem nome', (t) async {
    final api = pronta(), pdf = File('test/dados/laudo_inventado.pdf').readAsBytesSync();
    final c = await abrirComida(t, api, aparelho: AparelhoFalso(pdf: pdf));
    c.read(telaComidaProvider.notifier).state = TelaComida.exames;
    await assentar(t);
    await tocar(t, find.textContaining('PDF').last);
    await assentar(t);
    expect(c.read(telaComidaProvider), TelaComida.exameConferir);
    final lido = c.read(exameLidoProvider)!;
    expect(lido.itens, isNotEmpty);
    while (find.text('Está certo').evaluate().isNotEmpty) {
      await tocar(t, find.text('Está certo'));
    }
    await tocar(t, find.text('Guardar'));
    final e = api.ultima('exame') as Map;
    expect(e.keys.toSet(), {'data', 'itens'});
    expect(c.read(examesProvider).valueOrNull!.length, 1);
  });

  testWidgets('receita: "Fizemos esta" vira prato e conta a vez', (t) async {
    final api = pronta()..recs = [omelete()];
    final c = await abrirComida(t, api);
    await assentar(t);
    c.read(receitaAbertaProvider.notifier).state = 'rec-omelete';
    c.read(telaComidaProvider.notifier).state = TelaComida.receita;
    await assentar(t);
    await tocar(t, find.text('Fizemos esta'));
    expect(c.read(pratoProvider)!.itens.keys, containsAll(['ovos', 'legumes']));
    await tocar(t, find.text('Guardar'));
    final (chave, r) = api.ultima('receita') as (String, Map<String, dynamic>);
    expect(chave, 'rec-omelete');
    expect(r['feita'], 4);
    expect(r.containsKey('chave'), isFalse);
  });

  testWidgets('nada de dinheiro nem de culpa em nenhuma tela', (t) async {
    final c = await abrirComida(t, pronta(), contas: 9);
    for (final x in [TelaComida.hoje, TelaComida.despensa, TelaComida.comer, TelaComida.tipoComida, TelaComida.casaTem, TelaComida.mercado, TelaComida.semana, TelaComida.meu]) {
      c.read(telaComidaProvider.notifier).state = x;
      await assentar(t);
      expect(find.textContaining(r'R$'), findsNothing);
      expect(find.textContaining(RegExp('falhou|proibido|errado', caseSensitive: false)), findsNothing);
    }
    expect(alimentos.length, greaterThan(20));
  });
}
