import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/core/reuniao/ideias_reuniao.dart';
import 'package:nosso_bolso_v3/core/reuniao/quando_reuniao.dart';
import 'package:nosso_bolso_v3/core/reuniao/reuniao.dart';

final domingo = DateTime(2026, 3, 15); // um domingo

void main() {
  test('todo domingo, na hora da casa; a de hoje conta até a hora chegar', () {
    final antes = proximasReunioes(domingo.add(const Duration(hours: 17, minutes: 59)), 18, null, quantas: 3);
    expect(antes, [DateTime(2026, 3, 15, 18), DateTime(2026, 3, 22, 18), DateTime(2026, 3, 29, 18)]);
    expect(proximasReunioes(domingo.add(const Duration(hours: 18)), 18, null, quantas: 3).first, DateTime(2026, 3, 22, 18));
    expect(proximasReunioes(DateTime(2026, 12, 30, 9), 19, null, quantas: 1), [DateTime(2027, 1, 3, 19)]);
  });

  test('trocar ou pular vale só para uma semana', () {
    final cedo = domingo.add(const Duration(hours: 10));
    expect(proximasReunioes(cedo, 18, {'domingo': '2026-03-15', 'em': '2026-03-16T18'}, quantas: 2), [DateTime(2026, 3, 16, 18), DateTime(2026, 3, 22, 18)]);
    expect(proximasReunioes(cedo, 18, {'domingo': '2026-03-15', 'em': ''}, quantas: 2), [DateTime(2026, 3, 22, 18)]);
    // Na segunda, a troca ainda vale; na semana seguinte, some sozinha.
    expect(proximasReunioes(DateTime(2026, 3, 16, 9), 18, {'domingo': '2026-03-15', 'em': '2026-03-16T18'}, quantas: 1), [DateTime(2026, 3, 16, 18), DateTime(2026, 3, 22, 18)]);
    expect(proximasReunioes(DateTime(2026, 3, 18), 18, {'domingo': '2026-03-15', 'em': '2026-03-16T18'}, quantas: 1), [DateTime(2026, 3, 22, 18)]);
    expect(relatorioPronto(cedo, null), isTrue);
    expect(relatorioPronto(cedo, {'domingo': '2026-03-15', 'em': '2026-03-16T18'}), isFalse);
    expect(relatorioPronto(DateTime(2026, 3, 16), {'domingo': '2026-03-15', 'em': '2026-03-16T18'}), isTrue);
    expect(relatorioPronto(DateTime(2026, 3, 17), null), isFalse);
    expect(domingoDaTroca(DateTime(2026, 3, 15, 18, 1)), domingo);
    expect(domingoDaTroca(DateTime(2026, 3, 17)), domingo);
    expect(domingoDaTroca(DateTime(2026, 3, 18)), DateTime(2026, 3, 22));
  });

  test('o combinado avisa uma vez, no dia dele', () {
    final agora = DateTime(2026, 3, 15, 19);
    final l = horasDosCombinados([(dia: DateTime(2026, 3, 15), texto: 'a'), (dia: DateTime(2026, 3, 18), texto: 'b'), (dia: DateTime(2026, 3, 14), texto: 'c')], agora);
    expect([for (final x in l) (x.texto, x.hora)], [('a', DateTime(2026, 3, 15, 20)), ('b', DateTime(2026, 3, 18, 9))]);
  });

  test('combinados: os de hoje são novos, os de antes contam como foi', () {
    final r = Reuniao({
      'eu': {'id': 'a', 'treinos': 2, 'caminhadas': 1},
      'moradores': [{'id': 'a', 'nome': 'Ana Maria'}, {'id': 'b', 'nome': 'Bia'}],
      'combinados': [
        {'chave': 'x', 'texto': 'Velho', 'quem': 'b', 'dia': '2026-03-10', 'como': 'nao', 'em': '2026-03-08'},
        {'chave': 'y', 'texto': 'Novo', 'quem': '', 'dia': '2026-03-21', 'como': null, 'em': '2026-03-15'},
      ],
    });
    expect([for (final c in r.novos(domingo)) c.texto], ['Novo']);
    expect([for (final c in r.anteriores(domingo)) c.texto], ['Velho']);
    expect([r.nomeDe(''), r.nomeDe('a'), r.nomeDe('b'), r.nomeDe('z')], ['Todos juntos', 'Você', 'Bia', 'Alguém da casa']);
    expect(r.eu.texto, '2 treinos e 1 caminhada');
    final c = r.novos(domingo).first;
    expect(c.com(como: () => 'fez').com(como: () => null).como, isNull);
    expect(r.comCombinado(c.com(quem: 'b')).combinados.length, 2);
    expect(r.semCombinado('x').combinados.length, 1);

    final ideias = ideiasDeCombinado(null, r, domingo, evitar: ['Padaria'], lazer: (texto: 'Parque', dia: DateTime.saturday), reais: (v) => '$v');
    expect([for (final i in ideias.take(3)) i.texto], ['Procurar uma opção mais barata para Padaria', 'Parque', 'Velho']);
    expect(ideias[1].dia, DateTime(2026, 3, 21));
    expect({for (final i in ideias) i.texto}.length, ideias.length);
    expect(proximo(DateTime.sunday, domingo), DateTime(2026, 3, 22), reason: 'nunca hoje');
  });

  test('sem servidor, nada quebra e nada é inventado', () {
    const r = Reuniao({});
    expect((r.lida, r.hora, r.comida, r.movimento.total, r.semanas, oQueDeuCerto(null, r)).toString(), contains('false, 18, [0, 0, 0], 0, [], []'));
  });
}
