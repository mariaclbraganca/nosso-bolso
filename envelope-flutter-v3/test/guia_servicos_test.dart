import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/core/guia/avisos_guia.dart';
import 'package:nosso_bolso_v3/core/guia/passos_guia.dart';
import 'package:nosso_bolso_v3/core/guia/rotina.dart';
import 'package:nosso_bolso_v3/core/guia/servicos.dart';
import 'package:nosso_bolso_v3/core/guia/trabalho.dart';

const comidas = {'cafe': 'Pão com ovo', 'alm': 'Arroz e feijão', 'lanche': 'Banana', 'jantar': 'Omelete'};
final seg = DateTime(2030, 5, 20), dom = DateTime(2030, 5, 26);
Rotina rotina([Map<String, dynamic> mais = const {}]) => Rotina({
      'pronta': true, 'servicos': true, 'trabalhos': ['foto', 'fora', 'venda'], 'vende': 'doces', 'aula_dias': [1, 2, 3, 4, 5], 'cachorros': true, 'almoco': 'semana',
      'horas': {'acorda': 480, 'deita': 1470}, ...mais,
    });
const x = DadosGuia(comidas: comidas);
List<String> chaves(DiaGuia d, {Rotina? r, DateTime? dia}) => [for (final p in passosDoDia(r ?? rotina(), dia ?? seg, d: d, x: x)) p.chave];

void main() {
  test('nenhum dia possível tem duas coisas ao mesmo tempo, e o sono fica', () {
    var n = 0;
    for (final acorda in [420, 480, 510]) {
      for (final deita in [1380, 1470, 1530]) {
        for (final aula in [true, false]) {
          for (final tipo in ['', 'livre', 'foto', 'fora', 'venda']) {
            for (final (ini, ate) in [(540, 780), (600, 660), (780, 1050), (1080, 1380), (480, 1200), (720, 760)]) {
              for (final mais in [<String, dynamic>{}, {'leve': true}, {'dormi_tarde': true, 'atraso': {'alm': 45, 'estuda': 30}}]) {
                final r = rotina({'horas': {'acorda': acorda, 'deita': deita}}), d = DiaGuia({'servico': tipo, 'ini': ini, 'ate': ate, 'aula': aula, ...mais});
                final l = passosDoDia(r, seg, d: d, x: DadosGuia(comidas: comidas, reuniao: n.isEven ? 1140 : null)), onde = '$acorda $deita $aula $tipo $ini-$ate $mais';
                n++;
                // A reunião pode cair em cima de um serviço ou da aula: os dois são compromissos.
                final soltos = [for (final p in l) if (p.chave != 'reuniao') p];
                for (var i = 1; i < soltos.length; i++) {
                  expect(soltos[i].inicio, greaterThanOrEqualTo(soltos[i - 1].fim), reason: '$onde: ${soltos[i - 1].chave} e ${soltos[i].chave}');
                }
                expect(l.map((p) => p.chave).toSet().length, l.length, reason: onde);
                expect(l.last.chave, 'deitar', reason: onde);
                expect([for (final p in l) p.chave], contains('alm'), reason: 'almoça sempre: $onde');
                if (ate <= 1200) expect([for (final p in l) p.chave], contains('jantar'), reason: 'janta sempre: $onde');
                expect([for (final p in l) p.chave].toSet().containsAll(['luz', 'amanha']), isTrue, reason: onde);
              }
            }
          }
        }
      }
    }
    expect(n, greaterThan(1000));
  });

  test('chamaram de manhã: não faz o almoço da casa e almoça depois', () {
    final d = const DiaGuia().comServico('foto', ini: 540, ate: 780), l = passosDoDia(rotina(), seg, d: d, x: x);
    expect(foraNaHoraDeCozinhar(d), isTrue);
    expect(l.any((p) => p.chave == 'cozinha'), isFalse);
    expect(l.firstWhere((p) => p.chave == 'alm').inicio, greaterThanOrEqualTo(780));
    expect([for (final p in l) p.chave], containsAllInOrder(['mochila', 'servico', 'recebeu', 'copia', 'aula']));
  });

  test('serviço na hora da aula: a aula sai e o app sabe avisar', () {
    final d = const DiaGuia().comServico('fora', ini: 1080, ate: 1320);
    expect(aulaNoMesmoHorario(rotina(), seg, d), isTrue);
    expect(chaves(d), isNot(contains('aula')));
    expect(aulaNoMesmoHorario(rotina(), dom, d), isFalse);
  });

  test('vendas param a tempo da aula; sem aula vão até 18h30', () {
    PassoGuia v(DateTime dia) => passosDoDia(rotina(), dia, d: const DiaGuia({'servico': 'venda'}), x: x).firstWhere((p) => p.chave == 'venda');
    expect(v(seg).titulo, 'Vender doces');
    expect(v(seg).fim, 1085 - 45);
    expect(v(dom).fim, 1110);
  });

  test('sem escolher, pergunta como vai ser; depois não pergunta mais', () {
    expect(chaves(const DiaGuia()), contains('como'));
    expect(chaves(const DiaGuia({'servico': 'livre'})), isNot(contains('como')));
    expect(chaves(const DiaGuia({'servico': 'livre'}), dia: dom), isNot(contains('cozinha')));
    expect(chaves(const DiaGuia({'alm': true, 'servico': 'livre'}), dia: dom), contains('cozinha'));
    expect(chaves(const DiaGuia({'servico': 'livre'}), r: rotina({'cachorros': false, 'trabalhos': ['fora']})), isNot(anyOf(contains('dog1'), contains('edita1'))));
  });

  test('avisos: nenhum durante a aula, água durante o serviço', () {
    List<AvisoGuia> av(DiaGuia d) => avisosDoDia(rotina(), seg, passosDoDia(rotina(), seg, d: d, x: x), d: d);
    expect(av(const DiaGuia({'servico': 'livre'})).where((a) => a.minuto > 1085 && a.minuto < 1305), isEmpty);
    expect(av(const DiaGuia().comServico('fora', ini: 780, ate: 1050)).where((a) => a.minuto > 780 && a.minuto < 1050).every((a) => a.titulo == 'Hora da água'), isTrue);
  });

  test('fotos: divide o que falta pelos dias até a entrega', () {
    final l = trabalhosDeFoto([{'id': 'a', 'nome': 'Exemplo', 'total': 400, 'feitas': 120, 'entrega': '2030-05-24'}, {'id': 'b', 'total': 0}, 3]);
    expect(l.single.porDia(seg), 70);
    expect(fotosDeHoje(l, seg), 70);
    expect(l.single.com(500).faltam, 0);
    expect(prazoDito(l.single, DateTime(2030, 5, 25)), contains('já passou'));
    expect(l.single.porDia(DateTime(2030, 5, 23)), 280);
  });

  test('clientes contam por semana', () {
    final r = rotina(rotina().comClientes(seg, 2));
    expect(r.clientesDaSemana(dom), 2);
    expect(r.clientesDaSemana(DateTime(2030, 5, 27)), 0);
  });
}
