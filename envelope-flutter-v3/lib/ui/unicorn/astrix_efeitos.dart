import 'dart:math';
import 'package:flutter/material.dart';
import 'astrix_cabeca.dart' show ponto;
import 'astrix_pose.dart';

/// Efeitos do Astrix: fumaça pelo nariz (bravo), estrelas (feliz), linhas de
/// velocidade e poeira (correndo), lágrima (triste) e reticências (pensando).

void fumaca(Canvas c, double t) {
  for (var i = 0; i < 5; i++) {
    final f = (t * 2 + i / 5) % 1;
    final centro = ponto + Offset(-5 - 9 * f + sin(f * pi * 2 + i) * 2, -3 - 20 * f);
    final cor = AstrixCores.fumaca.withValues(alpha: (1 - f) * 0.7);
    c.drawCircle(centro, 2.5 + 6 * f, preenche(cor));
    c.drawCircle(centro + Offset(1.5 + 2 * f, -1.5 - 2 * f), 1.5 + 3.5 * f, preenche(Colors.white.withValues(alpha: (1 - f) * 0.45)));
  }
}

void estrelas(Canvas c, double t) {
  const cores = [Color(0xFFFFD34D), AstrixCores.rosaCrina, AstrixCores.turquesaClaro];
  for (var i = 0; i < 7; i++) {
    final a = i / 7 * 2 * pi + t * 2 * pi * 0.5;
    final d = 52 + sin(t * 2 * pi * 2 + i) * 6;
    final r = 3 + sin(t * 2 * pi * 3 + i).abs() * 2.5;
    _estrela(c, Offset(cos(a) * d - 6, sin(a) * d * 0.8 - 12), r, cores[i % 3]);
  }
}

void _estrela(Canvas c, Offset o, double r, Color cor) {
  final p = Path()
    ..moveTo(o.dx, o.dy - r)
    ..quadraticBezierTo(o.dx, o.dy, o.dx + r, o.dy)
    ..quadraticBezierTo(o.dx, o.dy, o.dx, o.dy + r)
    ..quadraticBezierTo(o.dx, o.dy, o.dx - r, o.dy)
    ..quadraticBezierTo(o.dx, o.dy, o.dx, o.dy - r)
    ..close();
  c.drawPath(p, preenche(cor));
}

void velocidade(Canvas c, double t) {
  for (var i = 0; i < 3; i++) {
    final f = (t * 3 + i / 3) % 1;
    final x = 48 + f * 20;
    final y = 2.0 + i * 12;
    c.drawLine(Offset(x, y), Offset(x + 12, y), traco(AstrixCores.turquesa.withValues(alpha: (1 - f) * 0.7), 2));
  }
  for (var i = 0; i < 3; i++) {
    final f = (t * 3 + i / 3) % 1;
    c.drawCircle(Offset(36 + f * 18, 52 - f * 6), 2 + f * 4, preenche(const Color(0xFFCFC6B4).withValues(alpha: (1 - f) * 0.6)));
  }
}

void lagrima(Canvas c, double t) {
  final y = -14 + (t % 1) * 14;
  final p = Path()
    ..moveTo(-27, y - 4)
    ..quadraticBezierTo(-24, y, -27, y + 3)
    ..quadraticBezierTo(-30, y, -27, y - 4)
    ..close();
  c.drawPath(p, preenche(AstrixCores.iris.withValues(alpha: 1 - (t % 1) * 0.6)));
}

void pensando(Canvas c, double t) {
  for (var i = 0; i < 3; i++) {
    final d = (t * 2 - i * 0.15) % 1;
    c.drawCircle(Offset(-6.0 + i * 8, -78 - sin(d * pi) * 4), 2.6, preenche(AstrixCores.azul.withValues(alpha: 0.75)));
  }
}
