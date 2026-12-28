import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/core/cuidar/alimentos.dart';
import 'package:nosso_bolso_v3/core/cuidar/cardapio.dart';
import 'package:nosso_bolso_v3/core/cuidar/cardapio_textos.dart';
import 'package:nosso_bolso_v3/core/cuidar/despensa/comidas.dart' as d;
import 'package:nosso_bolso_v3/core/cuidar/exames.dart';
import 'package:nosso_bolso_v3/core/cuidar/nutrientes.dart';
import 'package:nosso_bolso_v3/core/cuidar/nutrientes_prato.dart';

void main() {
  const almoco = {'arroz': 4.0, 'feijao': 1.0, 'carne': 1.0};
  Receita r(String n) => receitasBase.firstWhere((x) => x.nome == n);

  test('são 13 vitaminas e 14 minerais, e toda comida citada existe', () {
    expect(nutrientes.values.where((n) => n.vitamina).length, 13);
    expect(nutrientes.values.where((n) => !n.vitamina).length, 14);
    for (final n in nutrientes.values) {
      expect(n.comidas.isNotEmpty || n.fora.isNotEmpty, true, reason: n.nome);
      for (final c in n.comidas) {
        expect(alimentos.containsKey(c) || d.comidas.containsKey(c), true, reason: '${n.nome}: $c');
      }
      expect(n.marcador == null || marcadores.containsKey(n.marcador), true);
    }
  });

  test('só fala da semana com três dias registrados', () {
    expect(poucoNaSemana([[almoco], [almoco], []]), isEmpty);
    final p = poucoNaSemana([[almoco], [almoco], [almoco], []]);
    expect(p, containsAll(['a', 'c', 'e', 'k']));
    expect(p.contains('ferro'), false);
    expect(p.any((k) => !nutrientes[k]!.lembrar), false);
    expect(poucoNaSemana([[almoco], [almoco], [almoco]], fora: {'k'}).contains('k'), false);
  });

  test('um dia só ainda é pouco; dois já bastam', () {
    const fruta = {'laranja': 1.0};
    expect(poucoNaSemana([[fruta], [almoco], [almoco]]).contains('c'), true);
    expect(poucoNaSemana([[fruta], [fruta], [almoco]]).contains('c'), false);
  });

  test('a receita vale pelos ingredientes, e a escolha pesa o que faltou', () {
    final abobora = r('Arroz, ovo e abóbora refogada'), frango = r('Frango grelhado com arroz e salada');
    expect(nutrientesDe(abobora), contains('a'));
    expect(nutrientesDe(frango), containsAll(['b3', 'c']));
    expect(notaDosNutrientes(const {'a'}, abobora), .5);
    expect(notaDosNutrientes(nutrientes.keys.toSet(), abobora), 1.5);
    const m = Momento(hora: 12, pouco: {'a'}), sem = Momento(hora: 12);
    expect(notaDe(m, abobora) - notaDe(sem, abobora), .5);
    expect(motivos(m, abobora), contains('Tem vitamina A, que apareceu pouco na sua semana.'));
    expect(motivos(sem, abobora).join().contains('semana'), false);
  });

  test('quem evita leite não recebe leite como fonte', () {
    final l = comidasPara('calcio', ['leite', 'gluten']);
    expect(l.keys, ['couve', 'brocolis', 'feijao']);
    expect(comidasPara('cobre', ['gluten']).containsKey('aveia'), false);
    expect(temEmCasaDe('carne', {'carne-bovina': true}), true);
    expect(temEmCasaDe('carne', {'carne-bovina': false}), false);
  });
}
