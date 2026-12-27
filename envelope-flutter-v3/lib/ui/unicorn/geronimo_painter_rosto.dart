part of 'geronimo_painter.dart';

/// Olhos, rosto e brilhos.
extension _Rosto on GeronimoUnicornPainter {
  void _drawEyes(Canvas canvas) {
    final openFrac = (1.0 - blink).clamp(0.05, 1.0);

    // LEFT eye: smaller and squintier
    final hL = 7.0 * openFrac;
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(9, -21), width: 9, height: hL),
      _f(Colors.white),
    );
    if (hL > 1.5) {
      canvas.drawCircle(const Offset(9, -21), hL * 0.38, _f(_iris));
      _drawSwirl(canvas, const Offset(9, -21), hL * 0.28, t);
    }

    // RIGHT eye: bigger, wild
    final hR = 12.0 * openFrac;
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(20, -18), width: 14, height: hR),
      _f(Colors.white),
    );
    if (hR > 2.0) {
      canvas.drawCircle(const Offset(20.5, -17.5), hR * 0.38, _f(_iris));
      _drawSwirl(canvas, const Offset(20.5, -17.5), hR * 0.3, t * 1.3);
      canvas.drawCircle(const Offset(22, -19), 1.5, _f(Colors.white));
    }

    // Uneven scattered lashes
    final lash = _s(_iris.withValues(alpha: 0.7), 1.1);
    canvas.drawLine(const Offset(6, -26),  const Offset(5, -30),   lash);
    canvas.drawLine(const Offset(9, -27),  const Offset(9, -31),   lash);
    canvas.drawLine(const Offset(16, -25), const Offset(14, -29),  lash);
    canvas.drawLine(const Offset(19, -26), const Offset(19, -30),  lash);
    canvas.drawLine(const Offset(22, -25), const Offset(24, -28),  lash);
    canvas.drawLine(const Offset(25, -23), const Offset(27, -26),  lash);
  }

  void _drawSwirl(Canvas canvas, Offset center, double r, double phase) {
    final path = Path();
    for (int i = 0; i <= 14; i++) {
      final angle = (i / 14.0) * 2 * pi + phase * pi;
      final rad   = r * (1.0 - i / 16.0);
      final x     = center.dx + cos(angle) * rad;
      final y     = center.dy + sin(angle) * rad;
      if (i == 0) { path.moveTo(x, y); } else { path.lineTo(x, y); }
    }
    canvas.drawPath(path, _s(Colors.white.withValues(alpha: 0.65), 0.9));
  }

  void _drawFace(Canvas canvas) {
    final blush = Paint()..color = _blush.withValues(alpha: 0.28)..style = PaintingStyle.fill;
    canvas.drawOval(Rect.fromCenter(center: const Offset(7, -9), width: 11, height: 7), blush);
    canvas.drawOval(Rect.fromCenter(center: const Offset(30, -10), width: 10, height: 6), blush);

    canvas.drawCircle(const Offset(33, -5), 1.3, _f(_line));

    // Wild uneven grin
    final mouth = Path()
      ..moveTo(26, -5)
      ..quadraticBezierTo(30, -0, 36, -4);
    canvas.drawPath(mouth, _s(_iris.withValues(alpha: 0.45), 1.6));

    if (mood == UnicornMood.chaos || mood == UnicornMood.celebrate) {
      // Extra squiggle above the mouth — pure chaos energy
      final squiggle = Path()
        ..moveTo(27, -7)
        ..cubicTo(29, -9, 31, -5, 33, -7)
        ..cubicTo(35, -9, 36, -6, 37, -7);
      canvas.drawPath(squiggle, _s(_m2.withValues(alpha: 0.4), 1.0));
    }

    if (mood == UnicornMood.thinking) {
      final dotPaint = _f(_m5.withValues(alpha: 0.7 + sin(t * 2 * pi) * 0.3));
      for (int i = 0; i < 3; i++) {
        final delay = (t - i * 0.15).clamp(0.0, 1.0);
        final dotY  = -46.0 - sin(delay * pi) * 5;
        canvas.drawCircle(Offset(-8.0 + i * 6, dotY), 2.2, dotPaint);
      }
    }
  }

  void _drawConfettiSparkles(Canvas canvas) {
    final confettiColors = [_m1, _m2, _m3, _m4, _m5, _m6];
    for (int i = 0; i < 8; i++) {
      final angle = (i / 8.0) * 2 * pi + t * 2.2 * pi;
      final dist  = 38.0 + sin(t * 2 * pi + i * 0.7) * 10;
      final cx    = cos(angle) * dist;
      final cy    = sin(angle) * dist - 14;
      final w     = 4.0 + sin(t * pi + i * 1.3) * 2.0;
      final rot   = t * 6 * pi + i * 0.7;
      final color = confettiColors[i % confettiColors.length];
      canvas.save();
      canvas.translate(cx, cy);
      canvas.rotate(rot);
      canvas.drawRect(
        Rect.fromCenter(center: Offset.zero, width: w, height: 2.0),
        _f(color.withValues(alpha: sparkle * 0.9)),
      );
      canvas.restore();
    }
  }

}
