import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/core/cuidar/alimentos.dart';
import 'package:nosso_bolso_v3/core/cuidar/cardapio.dart';
import 'package:nosso_bolso_v3/core/cuidar/cardapio_textos.dart';
import 'package:nosso_bolso_v3/core/cuidar/despensa/aviso_comer.dart';
import 'package:nosso_bolso_v3/core/cuidar/despensa/comidas.dart';
import 'package:nosso_bolso_v3/core/cuidar/despensa/compra.dart';
import 'package:nosso_bolso_v3/core/cuidar/despensa/preparo.dart';

void main() {
  final tudo = <String, bool?>{for (final k in comidas.keys) k: true};
  Momento m({Map<String, bool?>? casa, bool forca = false, bool jejum = false, String freio = '', List<String> evita = const [], Set<String> perto = const {}}) =>
      Momento(hora: 12, tem: const {}, comidas: casa ?? tudo, fezForca: forca, emJejum: jejum, freio: freio, evita: evita, perto: perto);
  Receita r(String n) => receitasBase.firstWhere((x) => x.nome.startsWith(n));

  group('receitas ensinadas', () {
    test('tudo o que um passo usa está nos ingredientes, e todo ingrediente é usado', () {
      for (final x in receitasBase) {
        final g = x.guia!, usados = {for (final p in g.passos) ...p.$2};
        expect(usados, g.ing.keys.toSet(), reason: x.nome);
        expect(g.ing.keys.every(comidas.containsKey), isTrue, reason: x.nome);
        expect(x.itens.keys.every(alimentos.containsKey), isTrue, reason: x.nome);
        for (final i in g.ing.values) {
          expect(quanto(i.$1, i.$2), isNotEmpty);
        }
      }
    });
    test('o alimento do prato cobre todos os ingredientes que alguém pode evitar', () {
      for (final x in receitasBase) {
        final pratos = {for (final k in x.guia!.ing.keys) comidas[k]!.prato}..remove('');
        for (final e in restricoes.keys) {
          final nosIngredientes = contem({for (final p in pratos) p: 1}, [e]).isNotEmpty;
          if (nosIngredientes) expect(contem(x.itens, [e]), isNotEmpty, reason: '${x.nome} esconde $e');
        }
      }
    });
    test('quantidades em palavras', () {
      expect(quanto(1.5, 'un'), '1 e ½ unidades');
      expect(quanto(.25, 'un'), '¼ unidade');
      expect(quanto(3 * .25, 'un'), '¾ unidade');
      expect(quanto(4, 'col'), '4 colheres de sopa');
      expect(quanto(1200, 'g'), '1,2 kg');
      expect(quantoDe('arroz', 4, 'col'), '100 g (4 colheres de sopa)');
      expect(quantoDe('leite', 200, 'ml'), '200 g');
      expect(quantoDe('carne-bovina', 1240, 'g'), '1,24 kg');
      expect(quantoDe('sal', 1, 'pit'), '1 pitada');
      expect(quantoDe('ovos', 2, 'un', semGramas: true), '2 unidades');
      for (final x in receitasBase) {
        for (final e in x.guia!.ing.entries) {
          if (e.value.$2 != 'pit') expect(gramasDe(e.key, e.value.$1, e.value.$2), greaterThan(0), reason: '${x.nome}: ${e.key}');
        }
      }
    });
    test('tempo do passo', () {
      expect(minutosDoPasso('Ponha o ovo e frite por 2 minutos.'), 2);
      expect(minutosDoPasso('Esta receita usa arroz já cozido. Leva uns 20 minutos.'), 0);
      expect(minutosDoPasso('Pique o tomate.'), 0);
    });
  });

  group('por pessoa', () {
    test('quem treinou força recebe mais; com orientação médica, não', () {
      final f = r('Frango');
      expect(minhaParte(m(forca: true), f, 'frango'), 1.5);
      expect(paraTodos(m(forca: true), f, 'frango', 3), 3.5, reason: 'só a parte de quem treinou aumenta');
      expect(minhaParte(m(forca: true, freio: 'x'), f, 'frango'), 1);
      expect(minhaParte(m(), f, 'frango'), 1);
    });
    test('nenhum tipo mostra o que a pessoa evita', () {
      for (final t in tiposComida.keys) {
        for (final e in restricoes.keys) {
          for (final x in escolher(m(evita: [e]), t)) {
            expect(contem(x.itens, [e]), isEmpty, reason: '${x.nome} com $e');
          }
        }
      }
    });
    test('cada tipo tem comida quando a casa está cheia', () {
      for (final t in tiposComida.keys.where((t) => t != 'sempre')) {
        expect(escolher(m(), t).length, greaterThan(1), reason: t);
      }
      expect(escolher(m(), 'sempre', sempre: ['Sopa de legumes']).single.nome, 'Sopa de legumes');
    });
    test('usa primeiro o que estraga primeiro, e diz isso', () {
      final x = escolher(m(perto: {'abobora'}), 'refeicao').first;
      expect(x.nome, contains('abóbora'));
      expect(motivos(m(perto: {'abobora'}), x), contains('Usa abóbora, que estraga primeiro.'));
    });
  });

  group('o que tem em casa', () {
    test('acabou o principal: falta; acabou o tempero: não atrapalha', () {
      final c = {...tudo, 'frango': false, 'limao': false, 'sal': false};
      expect(m(casa: c).falta(r('Frango')), ['frango']);
      expect(motivos(m(casa: c), r('Frango')).first, 'Só falta comprar frango.');
    });
    test('não sabe se ainda tem: pede para conferir, não chama de falta', () {
      final c = {...tudo, 'ovos': null};
      expect(m(casa: c).falta(r('Omelete')), isEmpty);
      expect(motivos(m(casa: c), r('Omelete')).first, 'Confira se ainda tem ovos.');
    });
    test('falta algo dispensável: diz que dá para fazer sem', () {
      final c = {...tudo, 'tomate': false}, x = r('Omelete');
      expect(motivos(m(casa: c), x).first, 'Se não tiver tomate, dá para fazer sem.');
      expect(m(casa: c).temTudo(x), isFalse);
      expect(m().temTudo(x), isTrue);
    });
    test('casa vazia não sugere nada', () {
      expect(planejar(m(casa: {}), receitasBase), isEmpty);
      expect(escolher(m(casa: {}), 'refeicao'), isEmpty);
    });
  });

  group('quanto comprar', () {
    final batata = Ritmo(quanto: 2000, de: DateTime(2026, 11, 1), ate: DateTime(2026, 11, 21), dias: 20, porDia: 100);
    test('pelo consumo da casa', () {
      final c = Compra('batata', dias: 15, casa: 3, ritmo: batata);
      expect(c.texto(c.n), '1,5 kg');
      expect(c.perto, 'Perto de 10 batatas');
      expect(c.porque, 'Na sua casa, 1 kg dura uns 10 dias.');
      expect(c.quantoVeio, '2 kg');
    });
    test('o que estraga não passa do prazo', () {
      final c = Compra('alface', dias: 30, casa: 3);
      expect(c.n, 1);
      expect(c.porque, contains('Só para 5 dias'));
    });
    test('sem cupom, diz que ainda está aprendendo', () {
      final c = Compra('arroz', dias: 7, casa: 3);
      expect(c.aprendeu, isFalse);
      expect(c.texto(c.n), '2 pacotes de 1 kg');
      expect(c.porque, startsWith('Ainda estou aprendendo'));
    });
    test('dura menos compra mais; dura mais compra menos', () {
      final c = Compra('batata', dias: 15, casa: 3, ritmo: batata);
      Compra com(int s) => Compra('batata', dias: 15, casa: 3, ritmo: batata, corrigido: c.ajustar(s));
      expect(com(-1).dura, 8);
      expect(com(1).dura, 12);
      expect(com(-1).n, greaterThan(com(1).n));
      final pao = Compra('pao-frances', dias: 7, casa: 1, corrigido: 1);
      expect(pao.ajustar(-1).isFinite, isTrue, reason: 'já dura 1 dia: não divide por zero');
    });
    test('a pessoa mudou: vale a escolha dela', () {
      final c = Compra('batata', dias: 15, casa: 3, ritmo: batata, mudou: 6);
      expect(c.texto(c.n), '3 kg');
      expect(c.porque, 'Você mudou. Eu tinha sugerido 1,5 kg.');
    });
    test('todo alimento dá uma quantidade que faz sentido', () {
      for (final k in comidas.keys) {
        for (final d in [1, 7, 15, 30, 60]) {
          expect(Compra(k, dias: d, casa: 3).n, inInclusiveRange(1, 60), reason: '$k $d');
        }
      }
    });
  });

  test('achar pelo começo do nome e pela fala', () {
    final nomes = {for (final e in comidas.entries) e.key: e.value.nome};
    expect(parecidas('to', nomes).first.key, 'tomate');
    expect(parecidas('pao', nomes).map((e) => e.key), containsAll(['pao-frances', 'pao-de-forma']));
    expect(comidasDaFrase('comprei frango, tomates e pão francês', nomes), unorderedEquals(['frango', 'tomate', 'pao-frances']));
    expect(comidasDaFrase('batata doce e carne', nomes), unorderedEquals(['batata-doce', 'carne-bovina']));
    expect(comidasDaFrase('sal', nomes), ['sal'], reason: 'não vira salsicha');
  });

  test('aviso de comer: o primeiro leva a comida e a hora que passou fica para amanhã', () {
    final l = avisosDeComer(DateTime(2026, 12, 26, 19), '18:30', r('Omelete'), temTudo: true);
    expect(l.length, 3);
    expect(l.first.hora, DateTime(2026, 12, 27, 18, 30));
    expect(l.first.texto, 'Omelete de queijo e tomate: 10 minutos. Tem tudo em casa.');
    expect(l[1].texto, isNot(contains('Omelete')));
  });
}
