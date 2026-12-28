import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/core/cuidar/alimentos.dart';
import 'package:nosso_bolso_v3/core/cuidar/anamnese.dart';
import 'package:nosso_bolso_v3/core/cuidar/cardapio.dart';
import 'package:nosso_bolso_v3/core/cuidar/cardapio_textos.dart';
import 'package:nosso_bolso_v3/core/cuidar/exames.dart';

void main() {
  group('entender o que a pessoa escreveu', () {
    test('quantidades e nomes do dia a dia', () {
      final r = entender('2 ovos, arroz e meia banana');
      expect(r.itens['ovos'], 2);
      expect(r.itens['banana'], .5);
      expect(r.itens['arroz'], alimentos['arroz']!.padrao);
      expect(r.nao, isEmpty);
      expect(entender('uma concha e meia de feijão').itens['feijao'], 1.5);
      expect(gramas('frango', entender('500 g de frango').itens['frango']!), 500);
      final p = entender('150g de arroz, 0,2 kg de carne e 1 banana').itens;
      expect({for (final e in p.entries) e.key: gramas(e.key, e.value)}, {'arroz': 150, 'carne': 200, 'banana': 90});
      expect(gramas('leite', entender('200 ml de leite').itens['leite']!), 200);
    });
    test('o que não conhece volta para a pessoa', () {
      final r = entender('arroz e xilofone');
      expect(r.itens.keys, ['arroz']);
      expect(r.nao, ['xilofone']);
      expect(entender('').itens, isEmpty);
      expect(entender('Ameixa').itens, {'ameixa': 2.0});
      expect(entender('2 maçãs, 1 manga e 10 uvas').itens, {'maca': 2.0, 'manga': 1.0, 'uva': 10.0});
      expect(gramas('uva', entender('1 cacho de uva').itens['uva']!), 130);
      expect(gramas('melao', entender('200 g de melão').itens['melao']!), 200);
      for (final (t, k) in const [
        ('3 ameixas secas', 'ameixaseca'), ('uva passa', 'passa'), ('mexerica', 'tangerina'), ('salada de frutas', 'fruta'), ('uma fruta', 'fruta'), ('suco de laranja', 'suco'), ('água de coco', 'suco'),
        ('bolo de banana', 'doce'), ('vitamina de mamão', 'leite'), ('iogurte de morango', 'iogurte'), ('leite de coco', 'leite'), ('óleo de coco', 'azeite'), ('manteiga', 'azeite'),
      ]) {
        expect(entender(t).itens.keys, [k], reason: t);
      }
      // Medida e fermento não são comida.
      expect(entender('2 colheres de sopa de azeite').itens, {'azeite': 2.0});
      expect(entender('1 colher (sopa) de óleo').itens, {'azeite': 1.0});
      expect(entender('3 colheres (de sopa) de aveia').itens.keys, ['aveia']);
      expect(entender('1 colher de café de sal').itens, isEmpty);
      final f = entender('1 colher de sopa de fermento para bolo');
      expect(f.itens, isEmpty);
      expect(f.nao, hasLength(1), reason: 'volta para a pessoa ver');
      expect(entender('sopa').itens.keys, ['sopa']);
      expect(entender('1 xícara de café').itens.keys, ['cafe']);
      expect(entender('1 pedaço de bolo').itens.keys, ['doce']);
      expect(entender('100 ovos').itens['ovos'], 12, reason: 'número absurdo não passa');
    });
    test('"e meia" pode ser da medida ou do próximo alimento', () {
      expect(entender('1 pão e meio com ovo').itens['pao'], 1.5);
      expect(entender('arroz e meia concha de feijão').itens, {'arroz': 4.0, 'feijao': .5});
    });
    test('medida em português', () {
      expect(medidaCaseira('feijao', 1.5), '1 concha e meia');
      expect(medidaCaseira('feijao', .5), 'meia concha');
      expect(medidaCaseira('arroz', 4), '4 colheres');
      expect(medidaCaseira('arroz', .1), '');
    });
    test('em gramas, com o número exato da balança', () {
      expect(medida('arroz', 4), '100 g');
      for (final k in alimentos.keys) {
        for (final g in [1, 7, 137, 503, gramasMaximo]) {
          final volta = itensDe(guardarItens({k: deGramas(k, g)})['i'], guardarItens({k: deGramas(k, g)})['g']);
          expect(gramas(k, volta[k]!), g, reason: k);
        }
      }
      expect(itensDe({'arroz': 4}), {'arroz': 4.0}, reason: 'refeição antiga continua valendo');
      expect(itensDe({'arroz': 4}, {'arroz': 137, 'xis': 9, 'ovos': -1}).map((k, v) => MapEntry(k, gramas(k, v))), {'arroz': 137});
      expect(guardarItens({'arroz': deGramas('arroz', 137)}), {'i': {'arroz': 5.5}, 'g': {'arroz': 137}});
    });
    test('mais e menos caem em número redondo', () {
      double g(int x) => deGramas('frango', x);
      expect(medida('frango', tocarGramas('frango', g(137), mais: true)), '140 g');
      expect(medida('frango', tocarGramas('frango', g(137), mais: false)), '130 g');
      expect(medida('frango', tocarGramas('frango', g(140), mais: false)), '130 g');
      expect(tocarGramas('frango', g(10), mais: false), 0);
      expect(medida('ovos', tocarGramas('ovos', 1, mais: true)), '100 g');
    });
    test('todo alimento da tabela é achado pelo próprio nome', () {
      for (final e in alimentos.entries) {
        final p = e.value.palavras.split('|').first;
        expect(entender(p).itens.keys, contains(e.key), reason: p);
      }
    });
  });

  group('planejador', () {
    const tudo = {'ovos', 'frango', 'feijao', 'arroz', 'legumes', 'iogurte', 'fruta', 'aveia'};
    test('nunca sugere o que a pessoa evita, em nenhuma combinação', () {
      for (final e in restricoes.keys) {
        for (var h = 0; h < 24; h++) {
          for (final r in planejar(Momento(hora: h, tem: tudo, evita: [e], fezForca: h.isEven, emJejum: h % 3 == 0), receitasBase)) {
            expect(contem(r.itens, [e]), isEmpty, reason: '${r.nome} com $e');
          }
        }
      }
    });
    test('só usa o que tem em casa', () {
      final l = planejar(const Momento(hora: 12, tem: {'ovos', 'legumes'}), receitasBase);
      expect(l, isNotEmpty);
      for (final r in l) {
        expect(r.despensa.difference({'ovos', 'legumes'}), isEmpty);
      }
      expect(planejar(const Momento(hora: 12), receitasBase), isEmpty);
    });
    test('treino pede proteína; jejum pede algo leve', () {
      expect(planejar(const Momento(hora: 12, tem: tudo, fezForca: true), receitasBase).first.proteina, isTrue);
      expect(planejar(const Momento(hora: 12, tem: tudo, emJejum: true), receitasBase).first.leve, isTrue);
    });
    test('o prato trocado não oferece outro alimento proibido', () {
      final r = receitasBase.first; // frango, arroz e legumes
      final l = meuPrato(const Momento(hora: 12, tem: tudo, evita: ['carne', 'ovo'], fezForca: true), r).join(' ');
      expect(l, contains('feijão'));
      expect(l.toLowerCase(), isNot(contains('ovo')));
    });
    test('com freio do médico, não mexe em porção', () {
      final l = meuPrato(const Momento(hora: 12, tem: tudo, alvos: ['ferr', 'glic'], freio: 'x', fezForca: true), receitasBase.first);
      expect(l, ['Siga a orientação do seu médico para as porções.']);
    });
    test('anticoagulante: não aumenta verdura', () {
      expect(meuPrato(const Momento(hora: 12, tem: tudo, anticoagulante: true), receitasBase.first).join(), contains('quantidade de sempre'));
    });
    test('receita da família: selo muda por pessoa e por dia', () {
      final r = receitaDaCasa({'chave': 'r', 'nome': 'Omelete', 'ingredientes': '3 ovos\nsal\nlegumes', 'momentos': ['jantar'], 'modo': 'Bata\n\nAsse'});
      expect(r.passos, ['Bata', 'Asse']);
      expect(quandoFazer(const Momento(hora: 19, tem: tudo), r).quando, Quando.hoje);
      expect(quandoFazer(const Momento(hora: 8, tem: tudo), r).selo, 'Boa para jantar');
      expect(quandoFazer(const Momento(hora: 19, tem: {'legumes'}), r).texto, 'Falta ovos.');
      expect(quandoFazer(const Momento(hora: 19, tem: tudo, evita: ['ovo']), r).selo, 'Não para você');
    });
  });

  group('anamnese', () {
    test('calorias travam para menor de idade e para quem já sofreu com isso', () {
      expect(Anamnese(respostas: {'idade': 17}).semCalorias, isTrue);
      expect(Anamnese(comida: {'trava': true}).semCalorias, isTrue);
      expect(Anamnese(saude: ['comer']).semCalorias, isTrue);
      expect(Anamnese(respostas: {'idade': 40}).semCalorias, isFalse);
    });
    test('casos graves freiam as porções', () {
      expect(Anamnese(saude: ['diab']).freio, isNotEmpty);
      expect(Anamnese(respostas: {'cond': ['bari']}).freio, isNotEmpty);
      expect(Anamnese(respostas: {'cond': ['pressao']}).freio, isEmpty);
    });
    test('corpo conferido', () {
      expect(conferirCorpo('38', '170', ''), isNull);
      expect(conferirCorpo('', '', ''), isNull);
      expect(conferirCorpo('38', '1,70', ''), contains('altura'));
      expect(conferirCorpo('abc', '', ''), contains('idade'));
    });
    test('nenhum tira os outros', () {
      expect(alternar(['a', 'b'], 'nada'), ['nada']);
      expect(alternar(['nada'], 'a'), ['a']);
    });
  });

  group('exames', () {
    Exame ex(int mes, Map<String, Resultado> i) => Exame(DateTime(2026, mes, 10), i);
    const baixo = Resultado(18, de: 30, ate: 300), bom = Resultado(34, de: 30, ate: 300);
    test('alvo só quando a comida ajuda; o resto é do médico', () {
      final m = MeusExames([ex(6, const {'ferr': baixo, 'pota': Resultado(5.6, de: 3.5, ate: 5.1)})]);
      expect(m.alvos, ['ferr']);
      expect(m.paraMedico, contains('pota'));
    });
    test('creatinina fora ou freio pausam as sugestões', () {
      expect(MeusExames([ex(6, const {'ferr': baixo, 'crea': Resultado(2, de: .6, ate: 1.1)})]).alvos, isEmpty);
      expect(MeusExames([ex(6, const {'ferr': baixo})], freio: 'médico').alvos, isEmpty);
    });
    test('vale o mais novo, em qualquer ordem', () {
      final m = MeusExames([ex(12, const {'ferr': bom}), ex(6, const {'ferr': baixo})]);
      expect(m.alvos, isEmpty);
      expect(m.comparar('ferr'), 'Subiu de 18 para 34 e entrou na referência.');
    });
    test('unidade diferente não se compara', () {
      final m = MeusExames([ex(6, const {'ferr': Resultado(18, unidade: 'a')}), ex(12, const {'ferr': Resultado(34, unidade: 'b')})]);
      expect(m.comparar('ferr'), contains('unidades'));
    });
  });
}
