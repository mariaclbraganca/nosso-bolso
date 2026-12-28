import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/core/cuidar/anamnese.dart';
import 'package:nosso_bolso_v3/core/cuidar/cardapio.dart';
import 'package:nosso_bolso_v3/core/cuidar/plano_alimentar/em_casa.dart';
import 'package:nosso_bolso_v3/core/cuidar/plano_alimentar/escolha.dart';
import 'package:nosso_bolso_v3/core/cuidar/plano_alimentar/montar.dart';
import 'package:nosso_bolso_v3/core/cuidar/plano_alimentar/respostas.dart';
import 'package:nosso_bolso_v3/core/cuidar/plano_alimentar/trocas.dart';
import 'package:nosso_bolso_v3/core/providers/plano_alimentar_provider.dart';
import 'package:nosso_bolso_v3/screens/cuidar/alimentacao/navegacao.dart';
import 'apoio_comida.dart';
import 'apoio_fotos.dart';

RespostasPlano _p([Map<String, dynamic> r = const {}]) => RespostasPlano(
    {'obj': 'energia', 'sexo': 'm', 'dia': 'sentado', 'cond': ['nada'], 'rem': ['nada'], 'refs': ['cafe', 'almoco', 'lt', 'jantar'], ...r}, Anamnese(respostas: const {'ok': true, 'idade': 38, 'altura': 170, 'peso': 75}));

void main() {
  test('trocar: o que tem em casa vem na frente e nada com glúten aparece', () {
    final p = _p({'alerg': ['gluten', 'leite']}), x = PlanoDoDia(p).linha('cafe-pao')!;
    final o = opcoesDeTroca(p, x, const {'mandioca': true, 'pao-frances': true, 'tapioca': false});
    expect(o[EmCasa.tem], ['mandioca']);
    expect(o[EmCasa.acabou], ['tapioca']);
    expect(o[EmCasa.naoSei], containsAll(['semgluten', 'cuscuz']));
    for (final k in o.values.expand((x) => x)) {
      expect((trocas[k]!.grupo.kcal * x.quantoDe(k) - x.kcal).abs(), lessThanOrEqualTo(38), reason: k);
      if (trocas[k]!.grupo != x.grupo) expect(gramasTroca(k, x.quantoDe(k)), lessThanOrEqualTo(300), reason: k);
    }
    // Sem restrição, o pão comum aparece e o sem glúten não.
    final livre = _p(), y = PlanoDoDia(livre).linha('cafe-pao')!;
    expect(opcoesDeTroca(livre, y, const {}).values.expand((x) => x), allOf(contains('pao'), isNot(contains('semgluten'))));
  });

  test('comida de outro grupo entra na linha certa, com a quantidade dela', () {
    final eu = Anamnese(respostas: const {'ok': true, 'idade': 38, 'altura': 170, 'peso': 75});
    LinhaPlano com(Map<String, String> t) => PlanoDoDia(RespostasPlano(_p({'alerg': ['gluten']}).r, eu, trocasFeitas: t)).linha('cafe-pao')!;
    final antes = com(const {}), x = com(const {'cafe-pao': 'mandioca'});
    expect((x.comida, x.quanto), ('mandioca', (antes.porcoes * 75 / 65).round()));
    expect(com(const {'cafe-pao': 'macarrao'}).comida, antes.comida);
    expect(com(const {'cafe-pao': 'pao'}).comida, antes.comida);
  });

  test('com glúten: só para quem pediu, só quando escolhe, e some se desistir', () {
    RespostasPlano q(Map<String, dynamic> r, [Map<String, String> t = const {}]) => RespostasPlano(_p(r).r, _p().eu, trocasFeitas: t);
    const alerg = {'alerg': ['gluten']}, pediu = {...alerg, 'mesmo': ['gluten']}, forma = {'cafe-pao': 'forma'};
    String cafe(RespostasPlano p) => PlanoDoDia(p).linha('cafe-pao')!.comida;
    expect(cafe(q(alerg, forma)), 'tapioca');
    expect(cafe(q(pediu)), 'tapioca');
    expect(cafe(q(pediu, forma)), 'forma');
    expect(q(pediu).pode('forma'), false);
    expect(q(pediu).comGluten(GrupoTroca.pao), ['pao', 'forma', 'aveia']);
    expect(_p({'mesmo': ['gluten']}).comeGluten, false);
    final p = q(pediu, forma), d = PlanoDoDia(p);
    final receitas = [for (final e in d.refeicoes.entries) ...receitasDaRefeicao(p, const Momento(hora: 12), receitasBase, e.key, e.value, quantas: 50)];
    expect(receitas.any((r) => r.itens.containsKey('pao')), false);
  });

  testWidgets('pedir o pão comum, escolher e esconder de novo', (t) async {
    final r = planoRespondido({'cond': ['nada'], 'rem': ['nada'], 'quais': null, 'alerg': ['leite', 'gluten'], 'refs': ['cafe', 'almoco', 'lt', 'jantar']});
    if (pastaFotos.isNotEmpty) await t.runAsync(carregarLetras);
    final c = await abrirComida(t, ApiFalsa(p: {...respondido(an: {'peso': 80}), 'plano': r})..casaTem = casaCheia(mais: {'pao-de-forma': {'tem': true, 'em': diaTexto()}}));
    Future<void> trocar() async {
      c.read(linhaPlanoProvider.notifier).state = 'cafe-pao';
      c.read(telaComidaProvider.notifier).state = TelaComida.planoTroca;
      await assentar(t);
    }

    await trocar();
    expect(find.textContaining('Pão de forma'), findsNothing);
    await tocar(t, find.text('Eu como com glúten mesmo assim'));
    await t.ensureVisible(find.text('Não mostrar mais'));
    await assentar(t);
    await foto(t, 'gluten');
    await tocar(t, find.textContaining('Pão de forma'));
    expect(c.read(meuPlanoProvider)!.dia.linha('cafe-pao')!.comida, 'forma');
    expect(find.text('Dá energia. Tem glúten'), findsOneWidget);
    await foto(t, 'gluten_plano');
    await trocar();
    await t.pump(const Duration(seconds: 12)); // o aviso da troca sai da frente
    await assentar(t);
    await tocar(t, find.text('Não mostrar mais'));
    expect(c.read(meuPlanoProvider)!.dia.linha('cafe-pao')!.comida, isNot('forma'));
  });

  test('a opção OU prefere o que tem em casa', () {
    final p = _p(), d = PlanoDoDia(p), l = d.refeicoes['cafe']!;
    final sem = opcaoOu(p, 'cafe', l), casa = {'cuscuz', 'ovo', 'melancia'};
    final com = opcaoOu(p, 'cafe', l, tem: casa.contains);
    expect(com.map((x) => x.$1).toSet(), casa);
    expect(opcaoOu(p, 'cafe', l, tem: (_) => false), sem);
  });
}
