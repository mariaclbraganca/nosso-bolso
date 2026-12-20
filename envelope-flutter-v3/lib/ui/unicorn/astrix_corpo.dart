import 'dart:math';
import 'package:flutter/material.dart';
import 'astrix_pose.dart';

/// Corpo do Astrix de perfil, virado para a esquerda: pernas curtas com cascos
/// redondos turquesa, corpo gordinho, asinha nas costas e rabo de tufos.
/// Coordenadas lógicas com origem no centro do corpo.

const _quadris = [Offset(-14, 30), Offset(22, 30), Offset(-3, 28), Offset(31, 28)];

void pernasDeLonge(Canvas c, AstrixPose p) {
  _perna(c, _quadris[2], p.perna(2), AstrixCores.rosaLonge);
  _perna(c, _quadris[3], p.perna(3), AstrixCores.rosaLonge);
}

void pernasDePerto(Canvas c, AstrixPose p) {
  _perna(c, _quadris[1], p.perna(1), AstrixCores.rosa);
  _perna(c, _quadris[0], p.perna(0), AstrixCores.rosa);
}

void _perna(Canvas c, Offset quadril, double ang, Color cor) {
  c.save();
  c.translate(quadril.dx, quadril.dy);
  c.rotate(ang);
  c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-5.5, -4, 11, 22), const Radius.circular(5)), preenche(cor));
  final casco = Rect.fromCenter(center: const Offset(0, 19), width: 15, height: 10);
  c.drawOval(casco, preenche(AstrixCores.turquesa));
  c.drawArc(casco.deflate(2.5), pi * 1.1, pi * 0.6, false, traco(AstrixCores.turquesaClaro, 1.4));
  c.restore();
}

void corpo(Canvas c) {
  final r = Rect.fromCenter(center: const Offset(8, 18), width: 64, height: 40);
  c.drawOval(r, preenche(AstrixCores.rosa));
  // barriga um pouco mais escura, dá volume de pelúcia
  c.drawArc(r.deflate(3), pi * 0.15, pi * 0.7, false, traco(AstrixCores.rosaSombra.withValues(alpha: 0.35), 3));
}

void pescoco(Canvas c) {
  final p = Path()
    ..moveTo(-24, 14)
    ..quadraticBezierTo(-28, -2, -26, -14)
    ..lineTo(-6, -12)
    ..quadraticBezierTo(-2, 2, 2, 12)
    ..close();
  c.drawPath(p, preenche(AstrixCores.rosa));
}

void rabo(Canvas c, AstrixPose p) {
  c.save();
  c.translate(38, 12);
  c.rotate(p.rabo);
  const tufos = [(AstrixCores.laranja, -4.0, 5.0), (AstrixCores.amarelo, 0.0, 4.4), (AstrixCores.rosaCrina, 4.0, 3.6)];
  for (final (cor, dy, w) in tufos) {
    final s = Path()
      ..moveTo(0, dy * 0.3)
      ..cubicTo(8, dy - 6, 14, dy + 2, 20, dy - 4 + p.crina * 4);
    c.drawPath(s, traco(cor, w));
  }
  c.restore();
}

void asinha(Canvas c, AstrixPose p) {
  c.save();
  c.translate(6, 8);
  c.rotate(-p.asa * 0.7);
  final a = Path()
    ..moveTo(0, 2)
    ..quadraticBezierTo(14, -16, 32, -10)
    ..quadraticBezierTo(30, 2, 22, 8)
    ..quadraticBezierTo(10, 10, 0, 2)
    ..close();
  c.drawPath(a, preenche(AstrixCores.asa));
  final brilho = Path()
    ..moveTo(6, 0)
    ..quadraticBezierTo(16, -9, 27, -7);
  c.drawPath(brilho, traco(Colors.white.withValues(alpha: 0.65), 1.6));
  c.restore();
}
