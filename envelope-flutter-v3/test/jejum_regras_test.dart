import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/core/cuidar/horarios.dart';
import 'package:nosso_bolso_v3/core/cuidar/jejum_dias.dart';
import 'package:nosso_bolso_v3/core/cuidar/jejum_regras.dart';
import 'package:nosso_bolso_v3/core/cuidar/jejum_textos.dart';

final agora = DateTime(2026, 3, 10, 9, 0);
RegistroJejum reg(DateTime i, DateTime? f, {double? meta = 14}) => RegistroJejum(id: '$i', inicio: i, fim: f, meta: meta);

void main() {
  test('em jejum: etapas, falta e chegada', () {
    final m = MomentoJejum.em(agora: agora, plano: 14, inicioAtivo: agora.subtract(const Duration(hours: 9)), metaAtiva: 16);
    expect(m.emJejum, isTrue);
    expect(m.etapa.nome, 'Usando a reserva');
    expect(m.falta, const Duration(hours: 7));
    expect(m.etapas.map((e) => e.nome), isNot(contains('Jejum longo')), reason: 'plano de 16 h termina antes');
    expect(m.chegou, isFalse);
    final fim = MomentoJejum.em(agora: agora, plano: 14, inicioAtivo: agora.subtract(const Duration(hours: 14)), metaAtiva: 14);
    expect(fim.chegou, isTrue);
    expect(fim.etapa.nome, 'Mais gordura como energia');
  });

  test('relógio atrasado não gera tempo negativo', () {
    final m = MomentoJejum.em(agora: agora, plano: 12, inicioAtivo: agora.add(const Duration(minutes: 3)));
    expect(m.passou, Duration.zero);
    expect(m.etapaAtual, 0);
  });

  test('hora de comer: próximo começo, horário escolhido e parado', () {
    final fim = agora.subtract(const Duration(hours: 2));
    final m = MomentoJejum.em(agora: agora, plano: 14, fimUltimo: fim);
    expect(m.inicio, fim.add(const Duration(hours: 10)));
    expect(m.fim, m.inicio.add(const Duration(hours: 14)));
    expect(m.parte, closeTo(.2, .001));
    final escolhido = agora.add(const Duration(hours: 5));
    expect(MomentoJejum.em(agora: agora, plano: 14, fimUltimo: fim, proximo: escolhido).inicio, escolhido);
    expect(MomentoJejum.em(agora: agora, plano: 14, fimUltimo: fim, proximo: fim.subtract(const Duration(hours: 1))).inicio, m.inicio,
        reason: 'horário velho não vale');
    expect(MomentoJejum.em(agora: agora, plano: 14).parado, isTrue);
    expect(MomentoJejum.em(agora: agora, plano: 14, fimUltimo: agora.subtract(const Duration(days: 2))).parado, isTrue);
  });

  test('limites: entre 10 e 18 horas', () {
    expect(planosJejum.every((p) => p.$1 >= jejumMinimo && p.$1 <= jejumMaximo), isTrue);
    expect(conferirMeta(18), isNull);
    expect(conferirMeta(18.5), contains('18,5 h'));
    expect(conferirMeta(9), isNotNull);
    expect(conferirComeco(agora.subtract(const Duration(hours: 19)), agora), isNotNull);
    expect(conferirComeco(agora.subtract(const Duration(hours: 18)), agora), isNull);
    final i = agora.subtract(const Duration(hours: 20));
    expect(conferirFim(i, agora), contains('18 horas'));
    expect(conferirFim(i, agora, passouReal: const Duration(hours: 20)), isNull, reason: 'quem passou de verdade consegue guardar');
    expect(conferirFim(agora, agora), isNotNull);
    expect(planoDepoisDeCansar(16), 14);
    expect(planoDepoisDeCansar(12), 12);
  });

  test('horário digitado vira o dia certo', () {
    expect(ultimaVez(20, 0, agora), DateTime(2026, 3, 9, 20));
    expect(ultimaVez(8, 30, agora), DateTime(2026, 3, 10, 8, 30));
    expect(proximaVez(8, 30, agora), DateTime(2026, 3, 11, 8, 30));
    expect(proximaVez(20, 0, agora), DateTime(2026, 3, 10, 20));
    expect(quando(DateTime(2026, 3, 9, 20), agora), 'Ontem 20:00');
    expect(quando(DateTime(2026, 3, 13, 7, 5), agora), 'Sex 07:05');
    expect(relogio(const Duration(hours: 9, minutes: 5, seconds: 3)), '09:05:03');
    expect(relogio(const Duration(seconds: -5)), '00:00:00');
  });

  test('dias: o jejum conta no dia em que terminou, e descanso vale igual', () {
    final regs = [
      reg(DateTime(2026, 3, 8, 20), DateTime(2026, 3, 9, 10)),
      reg(DateTime(2026, 3, 9, 13), DateTime(2026, 3, 9, 15)),
      reg(DateTime(2026, 3, 9, 20), null),
    ];
    final extra = {
      '2026-03-08': {'descanso': true},
      '2026-03-09': {'agua_ml': 1500, 'descanso': true},
    };
    final l = diasDoJejum(regs, extra, agora);
    expect(l, hasLength(7));
    expect(l[5].horas, 14, reason: 'dois no mesmo dia: vale o mais longo');
    expect(l[5].descanso, isFalse);
    expect(l[5].agua, 1500);
    expect(l[4].cuidado, isTrue);
    expect(l[6].registro, isNull);
    expect(diasCuidados(regs, extra), 2);
    expect(proximaConquista(2), 3);
    expect(proximaConquista(400), 730);
  });

  test('ritmo de 24 horas divide o jejum na meia-noite', () {
    final regs = [reg(DateTime(2026, 3, 8, 20), DateTime(2026, 3, 9, 10)), reg(DateTime(2026, 3, 10, 6), null)];
    expect(trechosDoDia(regs, DateTime(2026, 3, 8), agora), [(1200, 1440)]);
    expect(trechosDoDia(regs, DateTime(2026, 3, 9), agora), [(0, 600)]);
    expect(trechosDoDia(regs, agora, agora), [(360, 540)]);
    expect(trechosDoDia(regs, DateTime(2026, 3, 7), agora), isEmpty);
  });

  test('linha do banco: estragada não derruba a tela', () {
    expect(RegistroJejum.ler({'id': 1, 'status': 'completo', 'iniciado_em': '2026-03-09T00:00:00Z'}), isNull);
    expect(RegistroJejum.ler({'id': 1, 'iniciado_em': 'x', 'status': 'em_andamento'}), isNull);
    expect(RegistroJejum.ler({'id': 1, 'iniciado_em': '2026-03-09T00:00:00Z', 'status': 'em_andamento'})!.ativo, isTrue);
  });

  test('saúde: caso marcado fecha o jejum até o médico liberar', () {
    expect(jejumFechado(['nenhum'], medicoLiberou: false), isFalse);
    expect(jejumFechado(['pref'], medicoLiberou: false), isFalse);
    expect(jejumFechado(['grav'], medicoLiberou: false), isTrue);
    expect(jejumFechado(['grav'], medicoLiberou: true), isFalse);
  });

  test('textos: sem promessa nem culpa', () {
    final tudo = [for (final e in [...etapasCorpo, ...etapasComer]) '${e.nome} ${e.resumo} ${e.texto}',
      for (final l in leiturasJejum) '${l.titulo} ${l.texto} ${l.mais}', for (final d in dicasJejum) '${d.$1} ${d.$2}'].join(' ').toLowerCase();
    for (final p in ['autofagia', 'desintox', 'quebrou', 'falhou', 'queima de gordura', r'r$']) {
      expect(tudo.contains(p), isFalse, reason: p);
    }
  });
}
