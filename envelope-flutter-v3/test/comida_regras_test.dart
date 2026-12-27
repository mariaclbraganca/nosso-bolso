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
      expect(entender('500 g de frango').itens['frango'], alimentos['frango']!.padrao, reason: 'peso não é número de filés');
    });
    test('o que não conhece volta para a pessoa', () {
      final r = entender('arroz e xilofone');
      expect(r.itens.keys, ['arroz']);
      expect(r.nao, ['xilofone']);
      expect(entender('').itens, isEmpty);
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
      expect(medida('feijao', 1.5), '1 concha e meia');
      expect(medida('feijao', .5), 'meia concha');
      expect(medida('arroz', 4), '4 colheres');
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
