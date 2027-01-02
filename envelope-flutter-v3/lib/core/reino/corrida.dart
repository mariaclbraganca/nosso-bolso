/// A corrida do guardião até a porta do castelo, e a entrada-espetáculo do Geronimo.
library;

import 'dart:math';
import 'mapa.dart';
import 'passeio.dart';
import 'pose.dart';

/// Corrida até a porta. Com [pontos], vai pela estrada dando cambalhota (o espetáculo).
class Corrida {
  Corrida(this.pontos, this.ini, this.dur, {this.show = false}) {
    for (var i = 1; i < pontos.length; i++) {
      final d = sqrt(pow(pontos[i].$1 - pontos[i - 1].$1, 2) + pow(pontos[i].$2 - pontos[i - 1].$2, 2));
      trechos.add(d);
      comprimento += d;
    }
  }
  final List<(double, double)> pontos;
  final double ini, dur;
  final bool show;
  final trechos = <double>[];
  double comprimento = 0;
  (double, double) get fim => pontos.last;
}

/// Caminho do espetáculo: sai de onde está, pega a estrada, contorna a rotatória e chega à porta.
List<(double, double)> rotaDoShow(double x, double y, Lugar castelo) => [
      (x, y),
      (195, y),
      if (y > rotatoria + 40) ...[(195, rotatoria + 42), (234, rotatoria), (195, rotatoria - 42)],
      (castelo.x, castelo.y + 10),
    ];

/// Duração da corrida do espetáculo: conforme a distância, entre 1,1 e 3,6 segundos.
double duracaoDoShow(double comprimento) => (comprimento / .4).clamp(1100.0, 3600.0);

/// Duração da corrida comum até a porta.
double duracaoDaCorrida(double distancia) => (distancia * 3.2).clamp(420.0, 900.0);

/// Move [e] pela corrida [c] e devolve a pose. Devolve também se a corrida acabou.
(Pose, bool) correr(Andante e, Corrida c, double ms) {
  final p = ((ms - c.ini) / c.dur).clamp(0.0, 1.0);
  e
    ..alvo = null
    ..truque = null
    ..ult = ms;
  if (!c.show) {
    final q = p * p * (3 - 2 * p);
    final (x0, y0) = c.pontos.first;
    final (x1, y1) = c.fim;
    e
      ..x = x0 + (x1 - x0) * q
      ..y = y0 + (y1 - y0) * q
      ..olha = x1 >= x0 ? 1 : -1;
    return (Pose(pulo: sin(p * pi * 5).abs() * 7), p >= 1);
  }
  var d = p * c.comprimento, i = 0;
  while (i < c.trechos.length - 1 && d > c.trechos[i]) {
    d -= c.trechos[i++];
  }
  final (ax, ay) = c.pontos[i];
  final (bx, by) = c.pontos[i + 1];
  final k = c.trechos[i] > 0 ? min(1.0, d / c.trechos[i]) : 1.0;
  e
    ..x = ax + (bx - ax) * k
    ..y = ay + (by - ay) * k;
  if ((bx - ax).abs() > 8) e.olha = bx > ax ? 1 : -1;
  return (Pose(gira: 360 * (p * c.comprimento / 90) * e.olha, pulo: sin(p * c.comprimento / 48 * pi).abs() * 20, chuta: true), p >= 1);
}

/// Entrando pela porta: três piruetas, diminuindo até sumir lá dentro. [p] de 0 a 1.
Pose entrarGirando(double p) {
  final m = 1 - .6 * p;
  return Pose(gira: 1080 * p, pulo: sin(p * pi) * 22 + p * 16, sx: m, sy: m, alfa: p > .72 ? max(0, 1 - (p - .72) / .28) : 1, chuta: true);
}

const _faseDaPerna = [0.0, pi, .9, pi + .9]; // frente e trás, de perto e de longe

/// Ângulo das quatro pernas (graus): andam conforme ele sai do lugar; parado, voltam para baixo.
List<double> pernas(Andante e, Pose o) {
  final ax = e.x + o.dx, ay = e.y + o.dy, andou = sqrt(pow(ax - (e.ax ?? ax), 2) + pow(ay - (e.ay ?? ay), 2));
  e
    ..ax = ax
    ..ay = ay
    ..passo = e.passo + (o.chuta ? .45 : andou * .24)
    ..anda = e.anda + ((o.chuta || andou > .04 ? 1 : 0) - e.anda) * .18;
  final abre = (e.jeito.louco ? 36 : 24) * e.anda;
  return [for (final f in _faseDaPerna) abre * sin(e.passo + f)];
}
