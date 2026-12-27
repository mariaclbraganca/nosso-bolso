import 'dart:math';
import 'package:flutter/material.dart';
import '../../core/providers/unicorn_team.dart';

part 'geronimo_painter_pernas.dart';
part 'geronimo_painter_rosto.dart';

const _body  = Color(0xFFFFF3E0);
const _line  = Color(0xFFFF6D00);
const _m1    = Color(0xFFFF1744);
const _m2    = Color(0xFFFF6D00);
const _m3    = Color(0xFFFFEA00);
const _m4    = Color(0xFF00E676);
const _m5    = Color(0xFF2979FF);
const _m6    = Color(0xFFD500F9);
const _iris  = Color(0xFF1A0A00);
const _blush = Color(0xFFFF6D00);
const _hoof  = Color(0xFFE65100);

/// Geronimo 🌀 — wild, chaotic, unpredictable.
/// Orange body, asymmetric swirly eyes, bent rainbow horn, spiky 6-color mane.
class GeronimoUnicornPainter extends CustomPainter {
  final UnicornMood mood;
  final double t;
  final double blink;
  final double tailWag;
  final double sparkle;

  GeronimoUnicornPainter({
    required this.mood,
    required this.t,
    required this.blink,
    required this.tailWag,
    required this.sparkle,
  });

  Paint _f(Color c) => Paint()..color = c..style = PaintingStyle.fill;
  Paint _s(Color c, double w) => Paint()
    ..color = c
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 120.0, size.height / 140.0);
    canvas.translate(60, 82);

    // Chaotic multi-frequency bounce
    double dy = 0;
    if (mood == UnicornMood.idle || mood == UnicornMood.chaos) {
      dy = sin(t * 2 * pi) * 3.5 + sin(t * 3.7 * pi + 0.4) * 1.5;
    }
    double sc = 1.0;
    if (mood == UnicornMood.celebrate || mood == UnicornMood.chaos) {
      sc = 1.0 + sin(t * 5 * pi) * 0.065 + sin(t * 7.3 * pi) * 0.02;
    }
    // Subtle body tilt for chaos mode
    final tilt = (mood == UnicornMood.chaos || mood == UnicornMood.celebrate)
        ? sin(t * 2 * pi + 0.8) * 0.07
        : 0.0;
    if (mood == UnicornMood.sad) dy = t * 4.0;

    canvas.translate(0, dy);
    canvas.scale(sc, sc);
    canvas.rotate(tilt);

    _drawTail(canvas);
    _drawBackLegs(canvas);
    _drawBody(canvas);
    _drawNeck(canvas);
    _drawFrontLegs(canvas);
    _drawHead(canvas);
    _drawMane(canvas);
    _drawHorn(canvas);
    _drawEyes(canvas);
    _drawFace(canvas);

    if ((mood == UnicornMood.celebrate || mood == UnicornMood.chaos) && sparkle > 0.05) {
      _drawConfettiSparkles(canvas);
    }

    canvas.restore();
  }

  void _drawBody(Canvas canvas) {
    final r = Rect.fromCenter(center: const Offset(0, 18), width: 58, height: 38);
    canvas.drawOval(r, _f(_body));
    canvas.drawOval(r, _s(_line, 0.9));
  }

  void _drawNeck(Canvas canvas) {
    final path = Path()
      ..moveTo(-4, -2)
      ..quadraticBezierTo(-6, 8, -4, 16)
      ..lineTo(12, 16)
      ..quadraticBezierTo(14, 8, 14, -2)
      ..close();
    canvas.drawPath(path, _f(_body));
    canvas.drawPath(path, _s(_line, 0.7));
  }

  void _drawHead(Canvas canvas) {
    canvas.drawCircle(const Offset(18, -16), 21, _f(_body));
    canvas.drawCircle(const Offset(18, -16), 21, _s(_line, 0.9));
    final snout = Rect.fromCenter(center: const Offset(33, -9), width: 16, height: 12);
    canvas.drawOval(snout, _f(_body));
    canvas.drawOval(snout, _s(_line, 0.7));
  }

  void _drawHorn(Canvas canvas) {
    // Bent / crooked horn — definitely not straight
    final path = Path()
      ..moveTo(9, -34)
      ..lineTo(7, -34)
      ..cubicTo(2, -48, 10, -60, 14, -66)
      ..cubicTo(20, -68, 26, -60, 25, -50)
      ..cubicTo(28, -42, 24, -34, 22, -34)
      ..close();

    final shader = const SweepGradient(
      colors: [_m1, _m2, _m3, _m4, _m5, _m6, _m1],
      stops: [0.0, 0.17, 0.34, 0.51, 0.67, 0.84, 1.0],
    ).createShader(const Rect.fromLTWH(0, -70, 30, 40));

    canvas.drawPath(path, Paint()..shader = shader..style = PaintingStyle.fill);

    if (mood == UnicornMood.chaos || mood == UnicornMood.celebrate) {
      canvas.drawCircle(
        const Offset(16, -52),
        12,
        Paint()
          ..color = _m3.withValues(alpha: sparkle * 0.35)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
      );
    }
  }

  void _drawMane(Canvas canvas) {
    // WILD spiky rainbow mane — 6 colors, maximum chaos
    final maneColors = [_m1, _m2, _m3, _m4, _m5, _m6];
    for (int i = 0; i < 6; i++) {
      final color  = maneColors[i];
      final ox     = (i - 2.5) * 1.5;
      final oy     = i * 0.7;
      final wobble = sin(t * 2 * pi + i * 1.4) *
          (mood == UnicornMood.chaos ? 3.0 : 1.2);
      final path = Path()
        ..moveTo(9 + ox, -33 + oy)
        ..cubicTo(
          -2 + ox + wobble, -20 + oy,
          -10 + ox - wobble, 2 + oy,
          -5 + ox + wobble * 0.5, 15 + oy,
        )
        ..lineTo(-3 + ox - wobble, 5 + oy)
        ..cubicTo(
          1 + ox, -10 + oy,
          9 + ox + wobble, -22 + oy,
          13 + ox, -30 + oy,
        )
        ..close();
      canvas.drawPath(path, _f(color));
    }
  }

  @override
  bool shouldRepaint(GeronimoUnicornPainter oldDelegate) =>
      oldDelegate.mood != mood || oldDelegate.t != t || oldDelegate.blink != blink ||
      oldDelegate.tailWag != tailWag || oldDelegate.sparkle != sparkle;
}
