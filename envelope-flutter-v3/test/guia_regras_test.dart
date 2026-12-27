import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/core/guia/avisos_guia.dart';
import 'package:nosso_bolso_v3/core/guia/passos_guia.dart';
import 'package:nosso_bolso_v3/core/guia/rotina.dart';

const comidas = {'cafe': 'Pão com ovo', 'alm': 'Já vem pronto', 'lanche': 'Banana', 'jantar': 'Omelete'};
final seg = DateTime(2030, 5, 20), sab = DateTime(2030, 5, 25), dom = DateTime(2030, 5, 26);

Rotina rotina([Map<String, dynamic> mais = const {}]) => Rotina({
      'pronta': true, 'sem': 3, 'sab': 3, 'materias': ['ing', 'cur', 'mes'], 'bike_sab': true,
      'horas': {'acorda': 420, 'sai': 450, 'volta': 760, 'chega': 1030, 'deita': 1455}, ...mais,
    });

void main() {
  const x = DadosGuia(comidas: comidas, pausa: 'Treino X');

  test('dia de trabalho: nada se encosta e termina na hora de dormir', () {
    for (final horas in [0, 1, 2, 3]) {
      for (final leve in [false, true]) {
        final r = rotina({'sem': horas}), l = passosDoDia(r, seg, x: x, d: DiaGuia({'leve': leve}));
        for (var i = 1; i < l.length; i++) {
          expect(l[i].inicio, greaterThanOrEqualTo(l[i - 1].fim), reason: '$horas $leve: ${l[i - 1].chave} e ${l[i].chave}');
        }
        expect([l.first.chave, l[l.length - 2].chave, l.last.chave], ['bom', 'p3', 'deitar']);
        expect(l.last.inicio, 1455);
        expect({for (final p in l) p.chave}.length, l.length, reason: 'sem repetir');
      }
    }
  });

  test('três horas de estudo cabem de segunda a sábado; domingo é descanso', () {
    List<String> est(DateTime d, [DiaGuia g = const DiaGuia()]) => [for (final p in passosDoDia(rotina(), d, x: x, d: g)) if (p.estudo) p.chave];
    expect(est(seg), ['ing', 'cur', 'mes']);
    expect(est(sab), ['ing', 'cur', 'mes']);
    expect(est(dom), isEmpty);
    expect(est(seg, const DiaGuia({'leve': true})), ['ing']);
    expect(materiasDoDia(rotina({'sem': 2}), seg).length, 2);
    expect(materiasDoDia(rotina({'sem': 2}), seg).last, isNot(materiasDoDia(rotina({'sem': 2}), DateTime(2030, 5, 21)).last));
    expect([for (final p in passosDoDia(rotina({'curso': 'Python'}), seg, x: x)) p.titulo], contains('Python'));
  });

  test('o estudo que não cabe sai, e o sono fica', () {
    final l = passosDoDia(rotina({'horas': {'acorda': 420, 'sai': 450, 'volta': 760, 'chega': 1030, 'deita': 1380}}), seg, x: x);
    expect([for (final p in l) if (p.estudo) p.fim].every((f) => f <= 1380 - 75), isTrue);
    expect([for (final p in l) if (p.estudo) p].length, 2);
  });

  test('atrasar empurra o que vem depois, sem passar por cima do sono', () {
    final antes = passosDoDia(rotina(), seg, x: x), depois = passosDoDia(rotina(), seg, x: x, d: const DiaGuia().atrasar('mexer', 45));
    int ini(List<PassoGuia> l, String k) => l.firstWhere((p) => p.chave == k).inicio;
    expect(ini(depois, 'mexer'), ini(antes, 'mexer') + 45);
    expect(ini(depois, 'banho'), ini(antes, 'banho') + 45);
    expect(ini(depois, 'deitar'), ini(antes, 'deitar'));
    final mexer = antes.firstWhere((p) => p.chave == 'mexer'), alm = antes.firstWhere((p) => p.chave == 'alm');
    expect(cabeAdiar(mexer, rotina(), seg, mexer.inicio + 5), isTrue);
    expect(cabeAdiar(alm, rotina(), seg, 745), isFalse, reason: 'vai voltar ao trabalho');
    expect(quantoAdiar(mexer, mexer.inicio + 5), 20);
  });

  test('agora: o que já começou, senão o próximo; o que passou não cobra', () {
    final l = passosDoDia(rotina(), seg, x: x);
    String? em(int m, [DiaGuia d = const DiaGuia()]) => passoDeAgora(l, d, m)?.chave;
    expect(em(400), 'bom');
    expect(em(426), 'cafe');
    expect(em(600), 'alm', reason: 'às 10h não manda sair de casa');
    expect(em(426, const DiaGuia().terminar('cafe', 'fez').terminar('bom', 'fez')), 'sair');
    expect(em(1456), 'deitar');
    expect(em(1456, const DiaGuia().terminar('deitar', 'fez').terminar('p3', 'fez').terminar('luz', 'fez').terminar('cabeca', 'fez')), isNull);
    expect(em(426, const DiaGuia().terminar('cafe', 'fez').voltar('cafe')), 'cafe');
  });

  test('meia-noite e dez ainda é a noite de hoje', () {
    expect((diaDoGuia(DateTime(2030, 5, 21, 0, 10)), minutoDoGuia(DateTime(2030, 5, 21, 0, 10))), (seg, 1450));
    expect((diaDoGuia(DateTime(2030, 5, 21, 4)), minutoDoGuia(DateTime(2030, 5, 21, 4))), (DateTime(2030, 5, 21), 240));
    expect([horaDita(450), horaDita(1455), horaDita(1080)], ['7h30', '0h15', '18h']);
  });

  test('sem página liberada, sem plano e sem conta, nada disso aparece', () {
    final l = passosDoDia(rotina(), seg);
    expect([for (final p in l) p.tipo], isNot(anyOf(contains('pausa'), contains('comer'), contains('conta'))));
    expect([for (final p in passosDoDia(rotina(), seg, x: const DadosGuia(contas: 2))) p.titulo], contains('2 contas para olhar'));
  });

  test('sábado de bicicleta; com dor, não; domingo tem a reunião', () {
    PassoGuia mexe(DiaGuia d, {bool pode = true}) => passosDoDia(rotina(), sab, d: d, x: DadosGuia(exercicio: 'Yoga', podeBicicleta: pode)).firstWhere((p) => p.chave == 'mexer');
    expect(mexe(const DiaGuia()).titulo, 'Bicicleta');
    expect(mexe(const DiaGuia({'como': 'dor'})).titulo, 'Yoga');
    expect(mexe(const DiaGuia(), pode: false).titulo, 'Yoga');
    final l = passosDoDia(rotina(), dom, x: const DadosGuia(comidas: comidas, reuniao: 1080));
    expect(l.firstWhere((p) => p.chave == 'reuniao').inicio, 1080);
    for (var i = 1; i < l.length; i++) {
      expect(l[i].inicio, greaterThanOrEqualTo(l[i - 1].fim), reason: l[i].chave);
    }
  });

  test('os horários não se atropelam', () {
    final r = rotina();
    expect(r.comHora('sai', 430), isNull);
    expect(r.comHora('sai', 440)!['sai'], 440);
    expect(r.comHora('deita', 30)!['deita'], 1470);
    expect(r.comHora('deita', 1410)!['deita'], 1410);
    expect(rotina({'fora': false}).ordem, ['acorda', 'deita']);
    final casa = passosDoDia(rotina({'fora': false}), seg, x: x);
    expect([for (final p in casa) p.chave], isNot(contains('sair')));
  });

  test('avisos: respeitam o que foi desligado e juntam a água', () {
    final l = passosDoDia(rotina(), seg, x: x), a = avisosDoDia(rotina(), seg, l);
    expect(a.map((e) => e.minuto).toSet().length, a.length, reason: 'dois avisos nunca na mesma hora');
    expect(a.length, lessThan(26));
    expect(a.where((e) => e.titulo == 'Treino X').single.discreto, isTrue);
    expect(a.any((e) => e.texto.contains('beba água')), isTrue);
    expect(avisosDoDia(rotina({'off': ['agua', 'comer']}), seg, l).any((e) => e.quem == 'raposa'), isFalse);
    expect(avisosDoDia(rotina({'avisos': false}), seg, l), isEmpty);
    expect(avisosDoDia(const Rotina({}), seg, l), isEmpty, reason: 'só avisa quem montou o guia');
    expect(horasDeAgua(rotina(), true).every((m) => m < 1455 - 120), isTrue);
  });
}
