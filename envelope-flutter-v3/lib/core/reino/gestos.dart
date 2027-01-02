/// A cena de cada guardião, feita entre um passeio e outro. [p] vai de 0 a 1.
library;

import 'dart:math';
import 'ficha.dart';
import 'mapa.dart';
import 'pose.dart';

const _creme = 0xFFFFF3D6, _vermelho = 0xFFE5202E, _cabo = 0xFF6B4A1F, _pata = 0xFF3B2A26;

List<Peca> _talo(double x, double y, double gira, double alfa) => [
      Peca('M${x - 4} ${y - 7}h8q-3 7 0 14h-8q3 -7 0 -14Z', cor: _creme, alfa: alfa, giro: gira, gx: x, gy: y),
      Peca('M${x - 4} ${y - 7}h8l-1 2.4h-6ZM${x - 4} ${y + 7}h8l-1 -2.4h-6Z', cor: _vermelho, alfa: alfa, giro: gira, gx: x, gy: y),
      Peca('M$x ${y - 7}q1 -3 3 -4', linha: _cabo, traco: 1.3, alfa: alfa, giro: gira, gx: x, gy: y),
    ];

/// A maçã nas patas da Raposinha. A cada mordida some um pedaço; na quarta sobra o talo.
List<Peca> maca(double x, double y, int mordidas) {
  if (mordidas >= 4) return _talo(x, y, 0, 1);
  const onde = [(-6.0, -3.0), (6.0, -2.0), (-5.0, 4.0), (5.0, 5.0)];
  return [
    Peca('M$x ${y - 7}q1 -4 4 -5', linha: _cabo, traco: 1.4),
    Peca('M${x + 2} ${y - 10}q5 -3 7 1q-4 2 -7 -1Z', cor: 0xFF5FB548),
    Peca(oval(x, y, 7.6, 7.6), cor: _vermelho),
    Peca(oval(x - 2.6, y - 2.8, 2, 2), cor: 0xFFFFFFFF, alfa: .45),
    for (final (dx, dy) in onde.take(mordidas)) Peca(oval(x + dx, y + dy, 4.2, 4.2), cor: _creme, recorte: oval(x, y, 7.6, 7.6)),
    Peca(oval(x - 7, y + 5, 3.4, 2.6), cor: _pata),
    Peca(oval(x + 7, y + 5, 3.4, 2.6), cor: _pata),
  ];
}

List<Peca> _peso(double y, double treme) => [
      Peca('M-33 0H27', linha: 0xFFC9CCD6, traco: 2.6, tx: treme, ty: y),
      for (final (x, h) in const [(-31.0, 9.0), (-25.0, 6.5), (25.0, 9.0), (19.0, 6.5)]) Peca(caixa(x - 2.4, -h, 4.8, h * 2, 1.6), cor: 0xFF2B2F45, tx: treme, ty: y),
    ];

double _min3(double a, double b, double c) => min(a, min(b, c));

/// Quanto dura a cena de cada um, em milissegundos. O Geronimo não tem cena: tem truques.
const duracaoDoGesto = <Guardiao, double>{
  Guardiao.astrix: 3600,
  Guardiao.raposa: 6800,
  Guardiao.ultrax: 8200,
  Guardiao.rabbit: 8000,
  Guardiao.happy: 5600,
  Guardiao.sweet: 3400,
};

/// [x], [y]: onde o guardião está; [casaX]: onde ele mora; [olha]: para que lado anda.
Pose gesto(Guardiao g, double p, {required double x, required double y, required double casaX, int olha = 1}) => switch (g) {
      Guardiao.astrix => _astrix(p, casaX),
      Guardiao.raposa => _raposa(p),
      Guardiao.ultrax => _ultrax(p),
      Guardiao.rabbit => _rabbit(p),
      Guardiao.happy => _happy(p, x, y),
      Guardiao.sweet => _sweet(p, olha),
      Guardiao.geronimo => const Pose(),
    };

// Astrix corre em volta do saco de dinheiro, de guarda.
Pose _astrix(double p, double casaX) {
  final a = pi + p * pi * 6, lado = casaX < 195 ? -1.0 : 1.0, dx = lado * (30 + 30 * cos(a)), dy = 10 * sin(a);
  return Pose(dx: dx, dy: dy, olha: sin(a) * lado > 0 ? -1 : 1, pulo: sin(p * pi * 18).abs() * 4, fx: '💰', fxX: lado * 30 - dx, fxY: -4 - dy, fxT: 22);
}

// Raposinha segura a maçã com as patas e come: leva à boca, morde, mastiga, até sobrar o talo.
Pose _raposa(double p) {
  const fim = .8;
  if (p >= fim) {
    final q = (p - fim) / (1 - fim);
    return Pose(pulo: sin(q * pi * 2).abs() * 8, fx: 'Hummm! ✨', fxX: 8, fxY: -84, fxT: 12, fxA: min(1, (1 - q) * 4), cena: q < .5 ? _talo(8 + q * 90, -20 - sin(q * 2 * pi) * 26, q * 700, 1 - q * 2) : const []);
  }
  final n = (p / fim * 4).floor(), t = (p / fim * 4) % 1, sobe = t < .3 ? t / .3 : t < .45 ? 1.0 : max(0.0, 1 - (t - .45) / .25);
  final ay = -17 - 15 * sobe, morde = t >= .3 && t < .45, mastiga = t >= .45, m = mastiga ? sin((t - .45) * 40) : 0.0;
  return Pose(sy: morde ? .95 : 1 + .025 * m, gira: morde ? 3 : 0, fx: morde ? 'nhac!' : '', fxX: 30, fxY: -52, fxT: 11, cena: [
    if (mastiga) ...[Peca(oval(-2.5, -37, 3.4 + m, 2.8), cor: 0xFFF9B8A8), Peca(oval(19.5, -37, 3.4 - m, 2.8), cor: 0xFFF9B8A8)],
    ...maca(8.4, ay, n + (t >= .4 ? 1 : 0)),
    if (mastiga)
      for (var i = 0; i < 3; i++)
        if ((t - .45) / .55 + i * .12 case final u when u < 1) Peca(oval(8.4 + (i - 1) * 5 * u, -32 + u * 22, 1, 1), cor: _creme, alfa: 1 - u),
  ]);
}

// Ultrax treina de verdade: pula corda contando e depois levanta o peso três vezes.
Pose _ultrax(double p) {
  if (p < .48) {
    final q = p / .48, c = cos(q * pi * 12), cy = -40 - 84 * c;
    return Pose(pulo: max(0, -c) * 13, sy: 1 + .04 * max(0, c), fx: '${min(6, (q * 6).floor() + 1)}', fxY: -98, fxT: 15, cena: [
      Peca('M-31 -32Q-2 ${cy.toStringAsFixed(1)} 27 -32', linha: 0xFFF4ECDD, traco: 2.2),
      Peca(caixa(-34, -37, 6, 10, 2), cor: 0xFFF28C28),
      Peca(caixa(24, -37, 6, 10, 2), cor: 0xFFF28C28),
    ]);
  }
  if (p > .92) return Pose(pulo: sin((p - .92) / .08 * pi) * 7, fx: 'Ufa! 💪', fxY: -92, fxT: 12, cena: _peso(-40, 0));
  final q = (p - .48) / .44, r = (q * 3) % 1, k = (1 - cos(r * 2 * pi)) / 2, by = -44 - 42 * k;
  return Pose(sy: .84 + .22 * k, sx: 1.08 - .08 * k, fx: '${min(3, (q * 3).floor() + 1)}', fxY: -110, fxT: 15, cena: [
    ..._peso(by, k > .85 ? sin(r * 90) * 1.2 : 0),
    if (k > .5) ...[
      Peca('M${14 + k * 6} ${-60 - k * 8}q2 4 0 5q-2 -1 0 -5Z', cor: 0xFF9BDDF5),
      Peca('M${-8 - k * 5} ${-58 - k * 6}q2 4 0 5q-2 -1 0 -5Z', cor: 0xFF9BDDF5),
    ],
  ]);
}

// Rabbit medita: respira devagar, flutua um pouco e uma luz calma cresce e diminui.
Pose _rabbit(double p) {
  final k = (1 - cos(p * pi * 4)) / 2, v = _min3(1, p * 5, (1 - p) * 5);
  return Pose(sx: 1 + .07 * k, sy: 1 + .07 * k, pulo: 6 * v, aura: 30 + 24 * k, auraA: .4 * v * (.35 + .65 * k), fx: '✨', fxY: -98 - 6 * k, fxA: v * k);
}

// Happy dá duas voltas correndo ao redor do seu castelo; atrás dele, some de vista.
Pose _happy(double p, double x, double y) {
  final c = lugar(casteloDoGuardiao(Guardiao.happy)), a = pi / 2 - p * pi * 4, w = _min3(1, p * 7, (1 - p) * 7);
  final ox = c.x + cos(a) * _min3(100, 372 - c.x, c.x - 18), oy = c.y + 10 + sin(a) * 20, tras = sin(a) < 0 && cos(a).abs() < .72;
  return Pose(dx: (ox - x) * w, dy: (oy - y) * w, olha: sin(a) > 0 ? 1 : -1, pulo: sin(p * pi * 26).abs() * 7, alfa: tras ? 0 : 1, fx: tras ? '' : '🎵', fxY: -92);
}

// Sweet pula e chama todo mundo para as missões.
Pose _sweet(double p, int olha) {
  final v = _min3(1, p * 6, (1 - p) * 6);
  return Pose(pulo: sin(p * pi * 5).abs() * 9, gira: -7 * v * olha, fx: 'Bora pras missões! 📣', fxY: -92, fxT: 11.5, fxA: v);
}
