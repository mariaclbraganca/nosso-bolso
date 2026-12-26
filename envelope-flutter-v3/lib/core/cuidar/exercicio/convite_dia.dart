/// O convite do dia: um por dia, no momento que a pessoa escolheu.
library;

import '../horarios.dart';

/// (hora, minuto) de cada momento; quem respondeu "cada dia é um dia" não recebe.
const horaDoConvite = {'acordar': (7, 0), 'trabalho': (18, 30), 'banho': (19, 0), 'dormir': (21, 0)};

/// Marca só os próximos três dias. Abrir o app marca de novo; quem ignora três
/// dias seguidos para de receber, sem cobrança.
List<DateTime> proximosConvites(DateTime agora, {required String? quando, required bool cuidouHoje}) {
  final h = horaDoConvite[quando];
  if (h == null) return const [];
  final l = <DateTime>[];
  for (var i = cuidouHoje ? 1 : 0; l.length < 3 && i < 5; i++) {
    final d = somaDias(soDia(agora), i), t = DateTime(d.year, d.month, d.day, h.$1, h.$2);
    if (t.isAfter(agora)) l.add(t);
  }
  return l;
}

String textoDoConvite(String? quando, int minutos) => switch (quando) {
      'acordar' => 'Bom dia! Seu cuidado de $minutos minutos está pronto.',
      'trabalho' => 'Chegou em casa? Seu cuidado de $minutos minutos está pronto.',
      'dormir' => 'Antes de dormir, um cuidado calmo de $minutos minutos.',
      _ => 'Seu cuidado de $minutos minutos está pronto.',
    };
