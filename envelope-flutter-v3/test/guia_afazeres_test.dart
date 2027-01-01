import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/core/afazeres/afazer.dart';
import 'package:nosso_bolso_v3/core/guia/avisos_guia.dart';
import 'package:nosso_bolso_v3/core/guia/encaixe_afazeres.dart';
import 'package:nosso_bolso_v3/core/guia/passos_guia.dart';
import 'package:nosso_bolso_v3/core/guia/rotina.dart';

final seg = DateTime(2030, 5, 20), sab = DateTime(2030, 5, 25), dom = DateTime(2030, 5, 26);
const comidas = DadosGuia(comidas: {'cafe': 'Pão', 'alm': 'Arroz', 'lanche': 'Fruta', 'jantar': 'Sopa'});
const fora = Rotina({'pronta': true, 'fora': true, 'sem': 1, 'sab': 1, 'materias': ['ing']});
const servicos = Rotina({'pronta': true, 'servicos': true, 'trabalhos': ['foto', 'fora'], 'cachorros': true, 'almoco': 'todos', 'horas': {'acorda': 480, 'deita': 1410}});
Afazer af(String t) => Afazer(chave: t, texto: t, quem: const ['u1'], de: 'u1');
final quatro = [for (final t in 'abcd'.split('')) af(t)];

List<PassoGuia> dia(Rotina r, DateTime q, List<Afazer> l, {DiaGuia d = const DiaGuia(), int minuto = 0}) => comAfazeres(r, q, passosDoDia(r, q, d: d, x: comidas), l, d: d, minuto: minuto);
List<PassoGuia> so(List<PassoGuia> l) => [for (final p in l) if (p.afazer.isNotEmpty) p];

void main() {
  test('em todo tipo de dia: nada se encosta, no máximo 3, e a comida e o sono não mudam', () {
    for (final r in [fora, servicos, const Rotina({'pronta': true, 'fora': false}), const Rotina({'pronta': true, 'horas': {'acorda': 420, 'sai': 450, 'volta': 760, 'chega': 1030, 'deita': 1455}})]) {
      for (final q in [seg, sab, dom]) {
        for (final d in [const DiaGuia(), const DiaGuia({'leve': true}), const DiaGuia({'servico': 'fora', 'ini': 840, 'ate': 1080}), const DiaGuia({'atraso': {'af-banho': 15, 'af-livre': 45}})]) {
          final antes = passosDoDia(r, q, d: d, x: comidas), l = dia(r, q, quatro, d: d), a = so(l), motivo = '${r.m} $q ${d.m}';
          expect(a.length, lessThanOrEqualTo(d.leve ? 1 : 3), reason: motivo);
          expect(a, isNotEmpty, reason: motivo);
          for (final p in antes) {
            final x = l.firstWhere((y) => y.chave == p.chave);
            p.chave == 'livre' ? expect(x.minutos, greaterThanOrEqualTo(30), reason: motivo) : expect((x.inicio, x.minutos), (p.inicio, p.minutos), reason: motivo);
          }
          for (final p in a) {
            expect(p.inicio, greaterThanOrEqualTo(r.fora && q == seg ? r.hora('chega') : 720), reason: motivo);
            for (final y in l) {
              if (y != p) expect(p.inicio < y.fim && p.fim > y.inicio, isFalse, reason: '$motivo ${p.chave} ${y.chave}');
            }
          }
        }
      }
    }
  });

  test('como na prévia: depois do banho e no começo do tempo livre', () {
    final a = so(dia(fora, seg, quatro));
    expect([for (final p in a) (p.chave, p.afazer)], [('af-banho', 'a'), ('af-livre', 'b')]);
    expect((a.first.quem, a.first.minutos), ('happy', 20));
  });

  test('o espaço que passou não cobra; feito não chama outro na mesma hora', () {
    final a = so(dia(fora, seg, quatro)).first;
    expect(so(dia(fora, seg, quatro, minuto: a.fim + 60)).first.chave, 'af-banho');
    expect([for (final p in so(dia(fora, seg, quatro, minuto: a.fim + 61))) (p.chave, p.afazer)], [('af-livre', 'a')]);
    final feito = const DiaGuia().terminar('af-banho', 'fez');
    expect([for (final p in so(dia(fora, seg, quatro.sublist(1), d: feito))) (p.chave, p.afazer)], [('af-livre', 'b')]);
  });

  test('trocar manda para o fim da fila; no dia leve só um', () {
    var d = paraOFimDaFila(const DiaGuia(), 'a', quatro);
    expect([for (final x in filaDoGuia(quatro, d)) x.chave], ['b', 'c', 'd', 'a']);
    d = paraOFimDaFila(d, 'b', quatro);
    expect([for (final x in filaDoGuia(quatro, d)) x.chave], ['c', 'd', 'a', 'b']);
    expect(so(dia(fora, seg, quatro, d: d.mudar('leve', true))).single.afazer, 'c');
  });

  test('15 minutos só enquanto cabem', () {
    final base = passosDoDia(fora, seg, x: comidas), p = so(dia(fora, seg, quatro)).first, jantar = base.firstWhere((x) => x.chave == 'jantar');
    expect(cabeAdiarAfazer(fora, seg, base, p, p.inicio), p.inicio + 15 + 20 <= jantar.inicio);
    expect(cabeAdiarAfazer(fora, seg, base, p, jantar.inicio - 30), isFalse);
  });

  test('serviço na hora: os da tarde vão para depois', () {
    const d = DiaGuia({'servico': 'fora', 'ini': 840, 'ate': 1080});
    for (final p in so(dia(servicos, seg, quatro, d: d))) {
      expect(p.fim <= 840 || p.inicio >= 1080, isTrue, reason: '${p.inicio}');
    }
  });

  test('desligado, ou sem guia, o dia segue como era', () {
    final x = {...fora.m, 'afazeres': false}, r = Rotina(x);
    expect(so(dia(r, seg, quatro)), isEmpty);
    expect(so(dia(const Rotina({}), seg, quatro)), isEmpty);
    expect((fora.vesperaNoGuia, r.vesperaNoGuia, const Rotina({}).vesperaNoGuia), (true, false, false));
    expect(Rotina({...fora.m, 'off': ['noite']}).vesperaNoGuia, isFalse);
    expect(Rotina({...fora.m, 'avisos': false}).vesperaNoGuia, isFalse);
  });

  test('o aviso da noite pergunta do amanhã e nenhum aviso diz o afazer', () {
    final l = avisosDoDia(fora, seg, dia(fora, seg, [af('Regar as plantas')]));
    expect(l.where((a) => '${a.titulo}${a.texto}'.contains('Regar')), isEmpty);
    expect(l.where((a) => a.texto.startsWith('Anote o dia de amanhã')).length, 1);
  });
}
