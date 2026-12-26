/// Datas e horários do módulo Cuidar, em português e no fuso do celular.
library;

const semanaCurta = ['Dom', 'Seg', 'Ter', 'Qua', 'Qui', 'Sex', 'Sáb'];
const semanaLonga = ['domingo', 'segunda', 'terça', 'quarta', 'quinta', 'sexta', 'sábado'];

String _dois(int n) => n.toString().padLeft(2, '0');

/// Domingo = 0, como em [semanaCurta].
int diaDaSemana(DateTime d) => d.weekday % 7;

String chaveDia(DateTime d) => '${d.year}-${_dois(d.month)}-${_dois(d.day)}';

DateTime soDia(DateTime d) => DateTime(d.year, d.month, d.day);

/// Soma dias pelo calendário (não por 24 horas).
DateTime somaDias(DateTime d, int n) => DateTime(d.year, d.month, d.day + n, d.hour, d.minute);

String horaTexto(DateTime d) => '${_dois(d.hour)}:${_dois(d.minute)}';

/// "14:05:09"; nunca negativo.
String relogio(Duration d) {
  final s = d.isNegative ? 0 : d.inSeconds;
  return '${_dois(s ~/ 3600)}:${_dois(s ~/ 60 % 60)}:${_dois(s % 60)}';
}

/// "2 h 05 min".
String horasMinutos(Duration d) {
  final m = d.isNegative ? 0 : d.inMinutes;
  return m < 60 ? '$m min' : '${m ~/ 60} h ${_dois(m % 60)} min';
}

/// "Hoje 20:00", "Amanhã 08:30", "Sex 20:00".
String quando(DateTime d, DateTime agora) {
  final dias = DateTime.utc(d.year, d.month, d.day).difference(DateTime.utc(agora.year, agora.month, agora.day)).inDays;
  final nome = switch (dias) { -1 => 'Ontem', 0 => 'Hoje', 1 => 'Amanhã', _ => semanaCurta[diaDaSemana(d)] };
  return '$nome ${horaTexto(d)}';
}

/// "14 h" ou "13,5 h".
String horasTexto(num h) {
  final v = (h * 10).round() / 10;
  return '${v == v.roundToDouble() ? v.round() : v.toString().replaceAll('.', ',')} h';
}

/// A última vez que o relógio marcou [hora]:[minuto] até [limite].
DateTime ultimaVez(int hora, int minuto, DateTime limite) {
  final d = DateTime(limite.year, limite.month, limite.day, hora, minuto);
  return d.isAfter(limite) ? somaDias(d, -1) : d;
}

/// A próxima vez que o relógio vai marcar [hora]:[minuto] depois de [limite].
DateTime proximaVez(int hora, int minuto, DateTime limite) => somaDias(ultimaVez(hora, minuto, limite), 1);
