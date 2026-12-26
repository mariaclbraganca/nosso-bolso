/// Transforma a sugestão em passos: movimento, descanso ou respiração.
library;

import 'escolha_treino.dart';
import 'movimentos.dart';

enum TipoPasso { ar, movimento, descanso }

class Passo {
  Passo.ar(this.segundos) : tipo = TipoPasso.ar, mov = '';
  Passo.descanso(this.segundos) : tipo = TipoPasso.descanso, mov = '';
  Passo.mov(this.mov, {this.nota = '', this.serie = 1, this.series = 1, this.forca = false, this.grupo = '', this.extra = 0, this.segundos}) : tipo = TipoPasso.movimento;
  final TipoPasso tipo;
  String mov, nota = '', grupo = '';
  int serie = 1, series = 1, extra = 0;
  bool forca = false;

  /// Tempo do passo; null = por repetições ou o tempo do próprio movimento.
  int? segundos;

  // Como foi, preenchido durante o treino.
  bool feito = false, cansou = false;

  /// No descanso: facil, certo ou dificil para o movimento anterior.
  String nota3 = '';

  Movimento get m => movimentos[mov]!;
  int? get tempo => segundos ?? m.segundos;
  int get repeticoes => m.reps! + extra;

  /// Duração prevista, com 6 segundos para se ajeitar.
  double get duracao => tipo != TipoPasso.movimento ? segundos!.toDouble() : (tempo?.toDouble() ?? repeticoes * 3.5) + 6;
}

int minutosDe(List<Passo> l) {
  final m = (l.fold(0.0, (t, x) => t + x.duracao) / 60).round();
  return m < 1 ? 1 : m;
}

List<Passo> montarTreino(Escolha e, Sugestao s) => switch (s.pratica) {
      'respirar' => [Passo.ar(s.minutos * 60)],
      'yoga' => _yoga(e, s),
      'pausa' => _pausa(e),
      _ => _forca(e, s),
    };

List<Passo> _pausa(Escolha e) => [
      for (final (i, m) in ['agacha', 'parede', 'arvore', 'joelho'].where(e.pode).take(2).indexed) ...[
        if (i > 0) Passo.descanso(10),
        Passo.mov(m),
      ],
    ];

List<Passo> _yoga(Escolha e, Sugestao s) {
  var l = roteirosYoga[s.yoga]!.$2.where(e.pode).toList();
  for (final i in const ['joelho', 'paredep', 'relaxa']) {
    if (l.length < 3 && !l.contains(i) && e.pode(i)) l.add(i);
  }
  if (s.minutos <= 3) l = l.take(3).toList();
  final voltas = s.minutos >= 20 ? 3 : s.minutos >= 10 ? 2 : 1, out = <Passo>[];
  for (var k = 0; k < voltas; k++) {
    for (final i in l) {
      if (i == 'relaxa' && k < voltas - 1) continue;
      out.addAll(movimentos[i]!.lados ? [Passo.mov(i, nota: 'lado direito'), Passo.mov(i, nota: 'lado esquerdo')] : [Passo.mov(i)]);
    }
  }
  // Estica ou encurta cada postura para caber no tempo escolhido.
  final ajeitar = out.length * 6, total = out.fold(0.0, (t, x) => t + x.duracao) - ajeitar;
  final escala = ((s.minutos * 60 - ajeitar) / total).clamp(1.0, 2.0);
  for (final x in out) {
    x.segundos = (x.m.segundos! * escala / 5).round() * 5;
  }
  return out;
}

List<Passo> _forca(Escolha e, Sugestao s) {
  final (quantos, descanso) = switch (s.minutos) { <= 3 => (2, 25), <= 5 => (3, 30), <= 10 => (4, 30), _ => (5, 40) };
  final ms = e.movimentosDeForca().take(quantos).toList();
  Passo passo(String i, int k, int de) {
    final g = grupoDe(i), x = e.a.extra(g), seg = movimentos[i]!.segundos;
    return Passo.mov(i, serie: k, series: de, forca: true, grupo: g, extra: x, segundos: seg == null ? null : (seg + x * 2.5).round());
  }

  final uma = ms.fold(0.0, (t, i) => t + passo(i, 1, 1).duracao + descanso);
  final series = ((s.minutos * 60 - (s.minutos > 3 ? 70 : 35)) / uma).round().clamp(1, 4);
  final aquecer = ['gato', 'joelho'].firstWhere(e.pode, orElse: () => 'joelho');
  final out = [if (s.minutos > 3) Passo.mov(aquecer, nota: 'aquecimento')];
  for (final i in ms) {
    for (var k = 1; k <= series; k++) {
      out
        ..add(passo(i, k, series))
        ..add(Passo.descanso(descanso));
    }
  }
  if (out.last.tipo == TipoPasso.descanso) out.last.segundos = 15;
  return out..add(Passo.mov(['crianca', 'paredep'].firstWhere(e.pode, orElse: () => 'paredep'), nota: 'alongamento'));
}
