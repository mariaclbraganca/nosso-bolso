/// Quando a reunião acontece: todo domingo, com a troca que a família fez
/// para uma semana só.
library;

import '../cuidar/horarios.dart';

/// O domingo de hoje ou o próximo.
DateTime proximoDomingo(DateTime agora) => somaDias(soDia(agora), (DateTime.sunday - agora.weekday) % 7);

/// {domingo: AAAA-MM-DD, em: AAAA-MM-DDTHH, ou '' para pular}
({DateTime domingo, DateTime? em})? _troca(Map<String, dynamic>? mudou) {
  final d = DateTime.tryParse('${mudou?['domingo']}'), em = '${mudou?['em'] ?? ''}';
  return d == null ? null : (domingo: d, em: em.isEmpty ? null : DateTime.tryParse('$em:00'));
}

/// As próximas reuniões, em ordem. A de hoje entra enquanto não chegou a hora.
List<DateTime> proximasReunioes(DateTime agora, int hora, Map<String, dynamic>? mudou, {int quantas = 8}) {
  final t = _troca(mudou), primeiro = proximoDomingo(agora);
  final l = [
    for (var i = 0; i < quantas; i++)
      if (somaDias(primeiro, 7 * i) case final d when t?.domingo != d) DateTime(d.year, d.month, d.day, hora),
    if (t?.em case final em?) em,
  ];
  return [for (final d in l) if (d.isAfter(agora)) d]..sort();
}

/// O relatório fica pronto no domingo, e no dia para onde a reunião mudou.
bool relatorioPronto(DateTime agora, Map<String, dynamic>? mudou) {
  final t = _troca(mudou), hoje = soDia(agora);
  if (t != null && t.em != null && soDia(t.em!) == hoje) return true;
  return agora.weekday == DateTime.sunday && !(t != null && t.domingo == hoje);
}

/// O domingo a que uma troca feita agora se refere: o de hoje, o que acabou de
/// passar (até terça) ou o próximo.
DateTime domingoDaTroca(DateTime agora) => agora.weekday <= DateTime.tuesday ? somaDias(soDia(agora), -agora.weekday) : proximoDomingo(agora);

const _dias = ['Segunda', 'Terça', 'Quarta', 'Quinta', 'Sexta', 'Sábado', 'Domingo'];
String nomeDoDia(DateTime d) => _dias[d.weekday - 1];

/// "Hoje", "Amanhã", "Sexta, dia 22".
String diaFalado(DateTime d, DateTime agora) => switch (diasDeDistancia(agora, d)) { 0 => 'Hoje', 1 => 'Amanhã', _ => '${nomeDoDia(d)}, dia ${d.day}' };

int diasDeDistancia(DateTime de, DateTime ate) => DateTime.utc(ate.year, ate.month, ate.day).difference(DateTime.utc(de.year, de.month, de.day)).inDays;

/// Uma vez por combinado, no dia dele: às 9h; às 20h se 9h já passou.
List<({DateTime hora, String texto})> horasDosCombinados(List<({DateTime dia, String texto})> l, DateTime agora) => [
      for (final c in l)
        for (final h in [9, 20])
          if (DateTime(c.dia.year, c.dia.month, c.dia.day, h) case final d when d.isAfter(agora) && (h == 9 || !DateTime(c.dia.year, c.dia.month, c.dia.day, 9).isAfter(agora)))
            (hora: d, texto: c.texto),
    ];
