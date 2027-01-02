/// O passeio solto dos guardiões pelo mapa, um de cada vez, sem um ficar na frente do outro.
library;

import 'dart:math';
import 'ficha.dart';
import 'gestos.dart';
import 'pose.dart';

class Alvo {
  Alvo(this.x, this.y, this.deX, this.deY, this.rola);
  final double x, y, deX, deY;
  final bool rola;
}

/// Um truque em andamento: a cena do guardião, ou bananeira e pirueta do Geronimo.
class Truque {
  Truque(this.tipo, this.ini, this.dur, {this.voltas = 1});
  final String tipo;
  final double dur;
  final int voltas;

  /// Começo do truque; anda para a frente enquanto a cena espera alguém sair do caminho.
  double ini, preso = 0;
}

/// Onde um guardião está e o que está fazendo. Tempo sempre em milissegundos.
class Andante {
  Andante(this.g, this.x, this.y, this.fase)
      : casaX = x,
        casaY = y;
  final Guardiao g;
  double x, y;
  final double fase, casaX, casaY;
  double? ult, espera, acena;
  Alvo? alvo;
  Truque? truque;
  bool fez = false;
  int olha = 1;

  /// Onde ele aparece de fato (com o deslocamento da cena) e o andar das pernas.
  double? ax, ay;
  double passo = 0, anda = 0;

  Jeito get jeito => guardioes[g]!.jeito;
  bool get emCena => truque?.tipo == 'gesto';
}

/// Distância entre um guardião e um ponto, em "corpos": cada um ocupa 62 por 58.
/// Quem está fazendo a sua cena ocupa mais, por causa dos objetos.
double lonjura(Andante o, double x, double y) {
  final dx = ((o.ax ?? o.x) - x) / 62, dy = ((o.ay ?? o.y) - y) / 58;
  return sqrt(dx * dx + dy * dy) / (o.emCena ? 1.4 : 1);
}

bool livre(double x, double y, Andante eu, double folga, Iterable<Andante> todos, {bool comAlvos = false}) {
  for (final o in todos) {
    if (identical(o, eu)) continue;
    if (lonjura(o, x, y) < folga) return false;
    final a = o.alvo;
    if (comAlvos && a != null && sqrt(pow((a.x - x) / 62, 2) + pow((a.y - y) / 58, 2)) < folga) return false;
  }
  return true;
}

double _entre(Random r, double a, double b) => a + r.nextDouble() * (b - a);

/// Um passo do passeio de [e]. Devolve a pose do instante e muda o lugar dele.
Pose passear(Andante e, double ms, Iterable<Andante> todos, Random r) {
  final j = e.jeito, dt = min(.05, max(0.0, ms - (e.ult ?? ms)) / 1000);
  e.ult = ms;
  final quieto = Pose(pulo: sin(ms / 500 + e.fase) * 1.2 + 1.2);
  final q = e.truque;
  if (q != null) {
    final p = (ms - q.ini) / q.dur;
    if (p >= 1) {
      e.truque = null;
      e.espera = ms + 250;
      return quieto;
    }
    if (q.tipo == 'gesto') {
      final o = gesto(e.g, p, x: e.x, y: e.y, casaX: e.casaX, olha: e.olha);
      if (o.dx == 0 && o.dy == 0) return o;
      // Cena que sai do lugar (a volta do Happy, a guarda do Astrix): espera quem estiver no caminho.
      final nx = e.x + o.dx, ny = e.y + o.dy, ax = e.ax ?? nx, ay = e.ay ?? ny;
      for (final outro in todos) {
        if (identical(outro, e)) continue;
        final d = lonjura(outro, nx, ny);
        if (d >= 1.1 || d >= lonjura(outro, ax, ay)) continue;
        q
          ..ini += dt * 1000
          ..preso += dt * 1000;
        if (q.preso > 2500) {
          e
            ..x = ax
            ..y = ay
            ..truque = null
            ..espera = ms + 250;
          return quieto;
        }
        return gesto(e.g, (ms - q.ini) / q.dur, x: e.x, y: e.y, casaX: e.casaX, olha: e.olha);
      }
      return o;
    }
    if (q.tipo == 'bananeira') return Pose(chuta: true, gira: 180 * min(1, min(p * 7, (1 - p) * 7)), pulo: 4 + sin(p * pi * 9).abs() * 6);
    return Pose(gira: 360.0 * q.voltas * p * e.olha, pulo: sin(p * pi) * 30);
  }
  if (e.alvo == null) {
    e.espera ??= ms + _entre(r, 0, 2500);
    if (ms < e.espera!) return quieto;
    if (j.louco && r.nextDouble() < .4) {
      e.truque = r.nextBool() ? Truque('bananeira', ms, _entre(r, 1400, 2400)) : Truque('pirueta', ms, 900, voltas: r.nextBool() ? 1 : 2);
      return quieto;
    }
    if (!j.louco && !e.fez && r.nextDouble() < .6 && livre(e.x, e.y, e, 1.5, todos)) {
      e.fez = true;
      e.truque = Truque('gesto', ms, duracaoDoGesto[e.g]!);
      return quieto;
    }
    e.fez = false;
    final esq = e.casaX < 195;
    final (x0, x1) = j.louco ? (e.casaX - 110, e.casaX + 110) : esq ? (e.casaX - 16, e.casaX + 34) : (e.casaX - 34, e.casaX + 16);
    final (y0, y1) = j.louco ? (e.casaY - 70, e.casaY + 70) : (e.casaY - 10, e.casaY + 36);
    // Só sai para um lugar vago, por um caminho que não cruza ninguém.
    for (var t = 0; t < 16 && e.alvo == null; t++) {
      final x = _entre(r, x0, x1).clamp(30.0, 360.0), y = _entre(r, y0, y1);
      if (!livre(x, y, e, 1.12, todos, comAlvos: true)) continue;
      if ([.4, .6, .8].any((k) => !livre(e.x + (x - e.x) * k, e.y + (y - e.y) * k, e, 1.02, todos))) continue;
      e.alvo = Alvo(x, y, e.x, e.y, j.louco && r.nextDouble() < .55);
    }
    if (e.alvo == null) {
      e.espera = ms + _entre(r, 400, 900);
      return quieto;
    }
  }
  final v = e.alvo!, falta = sqrt(pow(v.x - e.x, 2) + pow(v.y - e.y, 2)), anda = j.passo * dt;
  if ((v.x - e.x).abs() > 1) e.olha = v.x > e.x ? 1 : -1;
  if (falta <= anda) {
    e
      ..x = v.x
      ..y = v.y
      ..alvo = null
      ..espera = ms + _entre(r, j.descansoDe, j.descansoAte) * 1000;
    return quieto;
  }
  final nx = e.x + (v.x - e.x) / falta * anda, ny = e.y + (v.y - e.y) / falta * anda;
  // Alguém entrou no caminho: para onde está e escolhe outro rumo.
  for (final o in todos) {
    if (identical(o, e)) continue;
    final d = lonjura(o, nx, ny);
    if (d < 1.02 && d < lonjura(o, e.x, e.y)) {
      e
        ..alvo = null
        ..fez = true
        ..espera = ms + _entre(r, 300, 800);
      return quieto;
    }
  }
  e
    ..x = nx
    ..y = ny;
  final todo = max(1.0, sqrt(pow(v.x - v.deX, 2) + pow(v.y - v.deY, 2))), p = 1 - falta / todo;
  if (v.rola && todo > 50) return Pose(gira: 360.0 * (todo / 70).round() * p * e.olha, pulo: sin(p * pi) * 24);
  return Pose(pulo: sin(ms / (j.louco ? 70 : 130) + e.fase).abs() * j.pulo);
}
