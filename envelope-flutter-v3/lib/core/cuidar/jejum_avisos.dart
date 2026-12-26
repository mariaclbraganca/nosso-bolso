/// Quais avisos do jejum marcar no celular. Nenhum entre 21h e 8h.
library;

import 'horarios.dart';

typedef AvisoJejum = ({DateTime hora, String canal, String titulo, String texto});

const horaSilencio = 21, horaAcorda = 8;

bool emSilencio(DateTime d) => d.hour >= horaSilencio || d.hour < horaAcorda;

/// O primeiro momento permitido a partir de [d].
DateTime foraDoSilencio(DateTime d) {
  if (!emSilencio(d)) return d;
  final dia = d.hour >= horaSilencio ? somaDias(soDia(d), 1) : soDia(d);
  return DateTime(dia.year, dia.month, dia.day, horaAcorda);
}

/// [fimDoJejum] quando em jejum; [proximoInicio] quando comendo.
List<AvisoJejum> avisosDoJejum({
  required DateTime agora,
  required bool avisarFim,
  required bool avisarComeco,
  required bool avisarAgua,
  required int aguaHoje,
  required int metaAgua,
  DateTime? fimDoJejum,
  DateTime? proximoInicio,
}) {
  final l = <AvisoJejum>[
    if (avisarFim && fimDoJejum != null && fimDoJejum.isAfter(agora))
      (hora: foraDoSilencio(fimDoJejum), canal: 'jejum_janela', titulo: 'Você chegou onde queria', texto: 'Quando for comer, comece por algo leve.'),
  ];
  // Perto de começar: se cair no silêncio, não avisa (de manhã já não serviria).
  final antes = proximoInicio?.subtract(const Duration(minutes: 30));
  if (avisarComeco && antes != null && antes.isAfter(agora) && !emSilencio(antes)) {
    l.add((hora: antes, canal: 'jejum_janela', titulo: 'Seu horário de comer termina em 30 minutos', texto: 'Dá tempo de uma refeição com calma.'));
  }
  if (avisarAgua) {
    for (final (dia, bebeu) in [(soDia(agora), aguaHoje), (somaDias(soDia(agora), 1), 0)]) {
      if (bebeu >= metaAgua) continue;
      for (final h in const [10, 13, 16, 19]) {
        final hora = DateTime(dia.year, dia.month, dia.day, h);
        if (hora.isAfter(agora)) l.add((hora: hora, canal: 'jejum_hidratacao', titulo: 'Um copo de água?', texto: 'Só se tiver vontade. Um gole já conta.'));
      }
    }
  }
  return l;
}
