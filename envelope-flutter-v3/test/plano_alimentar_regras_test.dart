import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/core/cuidar/anamnese.dart';
import 'package:nosso_bolso_v3/core/cuidar/plano_alimentar/energia.dart';
import 'package:nosso_bolso_v3/core/cuidar/plano_alimentar/escolha.dart';
import 'package:nosso_bolso_v3/core/cuidar/plano_alimentar/montar.dart';
import 'package:nosso_bolso_v3/core/cuidar/plano_alimentar/perguntas.dart';
import 'package:nosso_bolso_v3/core/cuidar/plano_alimentar/remedios.dart';
import 'package:nosso_bolso_v3/core/cuidar/plano_alimentar/respostas.dart';
import 'package:nosso_bolso_v3/core/cuidar/plano_alimentar/textos.dart';
import 'package:nosso_bolso_v3/core/cuidar/plano_alimentar/trocas.dart';

const semNada = {'cond': ['nada'], 'rem': ['nada']};
RespostasPlano pessoa(Map<String, dynamic> r, {num idade = 35, num altura = 170, num peso = 75, Map<String, dynamic> an = const {}, Map<String, dynamic> comida = const {}, List<String> saude = const [], bool exame = false}) =>
    RespostasPlano(r, Anamnese(respostas: {'idade': idade, 'altura': altura, 'peso': peso, ...an}, comida: comida, saude: saude), exameEmPausa: exame);

/// kcal e proteína por 100 g na tabela TACO, como publicada.
const taco = {
  'arroz': (128, 2.5), 'batata': (52, 1.2), 'batatadoce': (77, .6), 'mandioca': (125, .6), 'cuscuz': (113, 2.2), 'polenta': (103, 2.3), 'pao': (300, 8.0), 'forma': (253, 9.4), 'aveia': (394, 13.9),
  'feijao': (76, 4.8), 'lentilha': (93, 6.3), 'ervilha': (74, 4.6), 'frango': (159, 32.0), 'bife': (219, 35.9), 'moida': (212, 26.7), 'porco': (210, 35.7), 'peixe': (122, 26.6), 'sardinha': (164, 32.2), 'ovo': (146, 13.3),
  'iogurte': (51, 4.1), 'minas': (264, 17.4), 'mussarela': (330, 22.6), 'requeijao': (257, 9.6), 'banana': (98, 1.3), 'maca': (56, .3), 'laranja': (37, 1.0), 'mamao': (45, .8), 'melancia': (33, .9), 'manga': (51, .9),
  'abacaxi': (48, .9), 'uva': (53, .7), 'goiaba': (54, 1.1), 'tangerina': (38, .8), 'azeite': (884, 0), 'castanha': (570, 18.5), 'amendoim': (606, 22.5), 'abacate': (96, 1.2),
};

void main() {
  test('cada troca vale perto da porção do grupo, pela tabela TACO', () {
    taco.forEach((k, v) {
      final t = trocas[k]!;
      expect(v.$1 * t.gramas / 100, closeTo(t.grupo.kcal, t.grupo.kcal * .12 + 1), reason: k);
      if (t.proteina != null) expect(v.$2 * t.gramas / 100, closeTo(t.proteina!, 1.2), reason: k);
    });
  });

  test('medida de casa', () {
    expect(medidaTroca('arroz', 3), '6 colheres de sopa (150 g)');
    expect(medidaTroca('feijao', 1), '½ concha (50 g)');
    expect(medidaTroca('leite', 1), '1 copo pequeno (150 ml)');
    expect(medidaTroca('arroz', 3, semGramas: true), '6 colheres de sopa');
  });

  test('remédio: igual entra, parecido pergunta, outro fica como escrito', () {
    expect(reconheceRemedio('zollpidem'), (nome: 'Zolpidem', classe: 'sono', certo: true));
    expect(reconheceRemedio('Valium 10mg')?.nome, 'Diazepam');
    for (final (a, b) in const [('bromazepan', 'Bromazepam'), ('diazepan', 'Diazepam')]) {
      final r = reconheceRemedio(a)!;
      expect((r.nome, r.certo), (b, false));
    }
    expect(reconheceRemedio('dipirona'), null);
    expect(separaRemedios('zolpidem, bromazepam e diazepam'), hasLength(3));
  });

  test('energia: as duas equações, feitas à mão', () {
    final h = Energia(pessoa({...semNada, 'sexo': 'h', 'dia': 'sentado', 'treino': '4'}));
    expect((h.eer, h.mifflin), ((2750, 2750), (2250, 2250))); // 2.733,9 e 2.258,4
    final x = Energia(pessoa(semNada));
    expect((x.eer, x.mifflin), ((2200, 2550), (1750, 1950)));
    final m = Energia(pessoa({...semNada, 'sexo': 'm', 'dia': 'carga', 'treino': '6'}));
    expect((m.eer, m.mifflin), ((2750, 2750), (2550, 2550)));
  });

  test('só diminui quando pode', () {
    bool d(Map<String, dynamic> r, [num peso = 95]) => Energia(pessoa({...semNada, 'obj': 'peso', ...r}, peso: peso)).diminui;
    expect(d({}), true);
    expect(d({}, 65), false);
    expect(d({'rem': ['litio']}), false);
    expect(d({'sofre': 'as'}), false);
  });

  test('freio vem da entrevista, do retrato, do exame, da idade e do remédio', () {
    expect(pessoa(semNada).freios, isEmpty);
    expect(pessoa({...semNada, 'cond': ['rim']}).freios, ['doença dos rins']);
    expect(pessoa(semNada, saude: ['diab']).freios, ['diabetes']);
    expect(pessoa(semNada, exame: true).freios, isNotEmpty);
    expect(pessoa(semNada, idade: 16).freios, isNotEmpty);
    expect(pessoa(semNada, peso: 50).freios, isNotEmpty);
    expect(pessoa({...semNada, 'mudou': 'perdi'}).freios, isNotEmpty);
    expect(pessoa({...semNada, 'rem': ['outro'], 'quais': [{'n': 'Insulina', 'c': 'glic', 'f': 'dia'}]}).freios, isNotEmpty);
    expect(pessoa(const {}).faltaSaude, ['cond', 'rem']);
  });

  test('retrato já respondido entra marcado e o que não come nunca aparece', () {
    final a = Anamnese(respostas: {'idade': 40, 'altura': 165, 'peso': 70, 'cond': ['pressao'], 'rem': ['anti'], 'nao': ['ovos'], 'rot': 'pe'}, comida: {'evita': ['leite'], 'obj': 'energia'});
    final r = respostasDoRetrato(a);
    expect(r, {'obj': 'energia', 'dia': 'pe', 'cond': ['pressao'], 'rem': ['coag'], 'alerg': ['leite'], 'evita': ['ovo']});
    final p = RespostasPlano(r, a);
    expect(p.podem(GrupoTroca.leite), isEmpty);
    expect(p.pode('ovo'), false);
    // Mesmo que a resposta da entrevista mude, o retrato continua valendo.
    expect(RespostasPlano({...r, 'alerg': ['nada'], 'evita': ['nada']}, a).podem(GrupoTroca.leite), isEmpty);
  });

  test('cuidado com remédio para dormir, sem mandar parar', () {
    final p = pessoa({...semNada, 'rem': ['sono'], 'quais': [for (final n in ['Zolpidem', 'Bromazepam']) {'n': n, 'c': 'sono', 'f': 'as'}]});
    final t = [for (final x in cuidadosPlano(p)) '${x.$1} ${x.$2}'].join(' ');
    for (final x in ['Zolpidem e Bromazepam', 'Jantar mais cedo', 'Nada de álcool', 'não pare o remédio']) {
      expect(t, contains(x));
    }
  });

  test('remédio em dúvida já vale o cuidado; "não tomo" tira a lista', () {
    final l = juntarRemedios(const [], 'bromazepan, ZOLPIDEM, zolpidem e dipirona');
    expect([for (final x in l) (x.nome, x.classe, x.duvida?.nome)], [('bromazepan', '', 'Bromazepam'), ('Zolpidem', 'sono', null), ('dipirona', '', null)]);
    final j = [for (final x in l) x.json];
    expect(pessoa({...semNada, 'rem': ['outro'], 'quais': [j.first]}).usa('sono'), true);
    expect(pessoa({...semNada, 'rem': ['outro'], 'quais': [{...j.first, 'ok': true}]}).usa('sono'), false);
    expect(pessoa({...semNada, 'quais': j}).usa('sono'), false);
  });

  test('com freio não sai dica de comida', () {
    final p = pessoa({...semNada, 'cond': ['rim', 'colest'], 'bom': ['nada']});
    expect(cuidadosPlano(p, alvosExame: ['ferr']).map((x) => x.$1), isNot(contains('Mais aveia, feijão e fruta')));
    expect(primeiraMudanca(p), null);
  });

  test('cinco mil pessoas inventadas: nada proibido, conta perto, jantar menor', () {
    final s = Random(7);
    T um<T>(List<T> l) => l[s.nextInt(l.length)];
    var avisos = 0, n = 0;
    for (var i = 0; i < 5000; i++) {
      final r = <String, dynamic>{};
      for (final q in perguntasPlano) {
        final o = q.opcoes.keys.toList();
        switch (q.tipo) {
          case TipoPergunta.uma: r[q.chave] = um(o);
          case TipoPergunta.numero: r[q.chave] = um(const [0, .5, 1, 2, 4, 7, 12]);
          case TipoPergunta.varias:
            final l = [for (final x in o) if (x != 'nada' && s.nextDouble() < .15) x];
            r[q.chave] = l.isEmpty ? [o.last] : l;
          default:
        }
      }
      r.addAll({'cond': ['nada'], 'mudou': 'nao'});
      final p = pessoa(r, idade: 19 + s.nextInt(60), altura: 150 + s.nextInt(45), peso: 50 + s.nextInt(70));
      if (p.freios.isNotEmpty) continue;
      n++;
      final d = PlanoDoDia(p), e = Energia(p);
      expect(d.refeicoes.length, greaterThanOrEqualTo(3));
      for (final x in d.linhas) {
        expect(p.pode(x.comida), true, reason: '${x.id} ${x.comida} $r');
        expect(x.porcoes, inInclusiveRange(1, 8));
        expect(x.id, isNot(contains('.')));
      }
      d.refeicoes.forEach((k, l) {
        for (final o in opcaoOu(p, k, l)) {
          expect(p.pode(o.$1), true);
        }
      });
      if (d.faltaEnergia || d.faltaProteina) avisos++;
      expect(d.kcal - e.alvo, lessThan(200), reason: '$r');
      expect(d.proteina / p.peso, lessThan(2.4));
      expect(orientacoesPlano(p, d), isNotEmpty);
      for (final q in perguntasPlano) {
        expect(p.dita(q), isNotEmpty);
      }
    }
    expect(n, greaterThan(3500));
    expect(avisos / n, lessThan(.2));
  });

  test('a troca escolhida vale, menos quando não pode', () {
    final eu = Anamnese(respostas: const {'idade': 35, 'altura': 170, 'peso': 75});
    String com(Map<String, dynamic> r) => PlanoDoDia(RespostasPlano(r, eu, trocasFeitas: const {'almoco-arroz': 'macarrao'})).linha('almoco-arroz')!.comida;
    expect(com(semNada), 'macarrao');
    expect(com({...semNada, 'alerg': ['gluten']}), 'arroz');
  });
}
