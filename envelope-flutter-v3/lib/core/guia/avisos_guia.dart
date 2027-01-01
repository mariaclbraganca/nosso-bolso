/// Os avisos de um dia. A água vai junto do aviso mais perto, para não encher.
library;

import 'passos_guia.dart';
import 'rotina.dart';
import 'servicos.dart';

typedef AvisoGuia = ({int minuto, String quem, String titulo, String texto, bool discreto});

/// O passo da noite que também pergunta como vai ser amanhã.
const passoDaVespera = {'cabeca', 'amanha'};
const _semAviso = {'livre', 'banho', 'reuniao', 'bike'}; // a reunião tem o alarme dela

/// Só acordado, sem interromper os descansos e parando 2 horas antes de dormir.
List<int> horasDeAgua(Rotina r, bool util, {bool aula = false}) {
  final acorda = r.hora('acorda'), deita = r.hora('deita'), l = <int>[];
  final livres = [
    if (aula) (r.saiParaAula, r.voltaDaAula),
    if (util) ...[(acorda, r.hora('sai') - 10), (r.hora('volta') - 45, r.hora('volta') - 10), (r.hora('chega') - 5, r.hora('chega') + 15)],
  ];
  for (var m = acorda; m < deita - 120; m += r.agua) {
    var t = m;
    for (final (a, b) in livres) {
      if (t >= a && t < b && m != acorda) t = b;
    }
    if (t < deita - 120 && !l.any((x) => t - x < 30)) l.add(t);
  }
  return l;
}

List<AvisoGuia> avisosDoDia(Rotina r, DateTime dia, List<PassoGuia> passos, {DiaGuia d = const DiaGuia()}) {
  if (!r.avisa) return const [];
  final off = r.desligados, l = [for (final p in passos) if (!_semAviso.contains(p.chave) && p.afazer.isEmpty && !d.acabou(p.chave) && !off.contains(p.tipo)) p];
  final agua = off.contains('agua') ? const <int>[] : horasDeAgua(r, r.fora && !r.servicos && dia.weekday <= DateTime.friday, aula: r.servicos && passos.any((p) => p.chave == 'aula'));
  final junto = <String>{}, so = <int>[];
  for (final m in agua) {
    final perto = l.where((p) => (p.inicio - m).abs() <= 30).toList()..sort((a, b) => (a.inicio - m).abs().compareTo((b.inicio - m).abs()));
    perto.isEmpty ? so.add(m) : junto.add(perto.first.chave);
  }
  return [
    for (final p in l)
      (minuto: p.inicio, quem: p.quem, titulo: p.titulo, texto: '${r.vesperaNoGuia && passoDaVespera.contains(p.chave) ? 'Anote o dia de amanhã e descanse a cabeça.' : p.texto}${junto.contains(p.chave) && p.chave != 'bom' && !p.texto.toLowerCase().contains('água') ? ' Aproveite e beba água.' : ''}', discreto: p.tipo == 'pausa' || p.tipo == 'conta' || p.chave == 'cabeca'),
    for (final m in so) (minuto: m, quem: 'raposa', titulo: 'Hora da água', texto: 'Um copo e a gente segue o dia.', discreto: false),
  ]..sort((a, b) => a.minuto.compareTo(b.minuto));
}
