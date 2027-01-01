import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/core/afazeres/afazeres.dart';
import 'package:nosso_bolso_v3/core/cuidar/horarios.dart';
import 'apoio_afazeres.dart';

void main() {
  final hoje = DateTime(2030, 5, 20, 15);
  Afazeres casa(List<Map<String, dynamic>> l, {List<String> antes = const []}) => Afazeres(casaInventada(l, antes: antes));

  test('lista colada vira um por linha, sem os marcadores', () {
    expect(umPorLinha('- Pão\n\n2) Leite\n[ ] Ovos\n3 ovos\n  • Café \n'), ['Pão', 'Leite', 'Ovos', '3 ovos', 'Café']);
    expect(umPorLinha('a' * 200).single.length, 80);
    expect(umPorLinha(' \n '), isEmpty);
  });

  test('cada coisa no seu lugar da lista', () {
    final a = casa([
      item('Hoje comum', dia: '2030-05-20'), item('Hoje primeiro', dia: '2030-05-20', imp: true), item('Ontem', dia: '2030-05-19'), item('Amanhã', dia: '2030-05-21'),
      item('Sexta', dia: '2030-05-24'), item('Um dia'), item('Feito', dia: '2030-05-20', st: 'f', em: '2030-05-20'), item('Pra lá', st: 'l', em: '2030-05-18'), item('Apagado', st: 'x', em: '2030-05-20'),
    ]);
    List<String> t(List<Afazer> l) => [for (final x in l) x.texto];
    expect(t(a.doDia(hoje)), ['Hoje primeiro', 'Hoje comum']);
    expect(t(a.deAntes(hoje)), ['Ontem']);
    expect(t(a.doDia(somaDias(hoje, 1))), ['Amanhã']);
    expect(a.diasAdiante(hoje), [DateTime(2030, 5, 24)]);
    expect(t(a.doDia(null)), ['Um dia']);
    expect(t(a.feitosEm(hoje)), ['Feito']);
    expect(t(a.praLa), ['Pra lá']);
    // O que outra pessoa criou e largou não aparece: só quem criou traz de volta.
    expect(casa([item('Da casa', de: 'u2', quem: ['u2', 'u1'], ok: ['u1'], st: 'l', em: '2030-05-18')]).praLa, isEmpty);
    expect(a.acha(chave('Apagado')), isNull);
  });

  test('convite espera a resposta e só entra na lista com o sim', () {
    final a = casa([item('Garagem', dia: '2030-05-21', de: 'u2', quem: ['u2', 'u1', 'u3'], ok: ['u3']), item('Passou', dia: '2030-05-01', de: 'u2', quem: ['u2', 'u1'])]);
    expect(a.convites(hoje).single.texto, 'Garagem');
    expect(a.abertos, isEmpty);
    final x = a.convites(hoje).single, sim = a.com([x.resposta('u1', true)]), nao = a.com([x.resposta('u1', false)]);
    expect(sim.abertos.single.texto, 'Garagem');
    expect(sim.comQuem(sim.abertos.single), 'Com todos da casa');
    expect([...nao.convites(hoje), ...nao.abertos], isEmpty);
    expect(a.com([x.resposta('u1', false).resposta('u1', null)]).convites(hoje), hasLength(1));
    final meu = casa([item('Feira', quem: ['u1', 'u2'], nao: ['u3'])]);
    expect(meu.comQuem(meu.abertos.single), 'Com Léo. Léo ainda não respondeu. Bia não pode desta vez');
  });

  test('no máximo três importantes por dia', () {
    final a = casa([item('A', dia: '2030-05-20', imp: true), item('B', dia: '2030-05-20', imp: true)]), d = DateTime(2030, 5, 20);
    Afazer novo(String c, DateTime? dia) => Afazer(chave: 'novo-$c-00', texto: c, dia: dia, quem: const ['u1'], de: 'u1', importante: true);
    expect([for (final x in a.comLimite([novo('1', d), novo('2', d), novo('3', null)])) x.importante], [true, false, true]);
    expect(a.comLimite([a.doDia(d).first]).single.importante, isTrue); // corrigir não conta em dobro
  });

  test('a sequência soma dias com algo feito e o descanso não tira nada', () {
    final a = casa([
      item('1', st: 'f', em: '2030-05-01'), item('2', st: 'f', em: '2030-05-02'), item('2b', st: 'f', em: '2030-05-02'), item('3', st: 'f', em: '2030-05-10'),
      item('Dos outros', de: 'u2', quem: ['u2', 'u1'], st: 'f', em: '2030-05-12'), // não respondi: não é meu
    ], antes: ['2028-01-01', '2028-01-02', '2028-01-03']);
    expect(a.sequencia, 6);
    expect(a.maisSeguidos, 3);
    expect(a.proximoMarco, 7);
    expect(a.casaNoMes(hoje), 4 + 5); // 5 dos outros, só o número
    expect((Afazeres.metaDaCasa(9), Afazeres.metaDaCasa(25)), (25, 50));
    final x = a.feitosEm(DateTime(2030, 5, 10)).single;
    expect(a.com([x.fazerEm(hoje)]).sequencia, 5); // desmarcar desconta
  });

  test('vai e volta do servidor sem perder nada', () {
    final x = Afazer(chave: 'abcdefgh', texto: 'Ler', dia: DateTime(2030, 5, 20), quem: const ['u1', 'u2'], de: 'u1', ok: const ['u2'], importante: true).feitoEm(DateTime(2030, 5, 21));
    expect(Afazer.de(x.json).json, x.json);
    expect(x.estado, {'st': 'f', 'dia': '2030-05-20', 'em': '2030-05-21', 'imp': true});
    expect(x.envio.keys, ['chave', 'texto', 'dia', 'quem', 'imp']);
  });
}
