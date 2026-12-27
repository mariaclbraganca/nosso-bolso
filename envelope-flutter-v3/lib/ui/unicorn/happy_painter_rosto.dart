part of 'happy_painter.dart';

/// Olhos, rosto e brilhos.
extension _Rosto on HappyPainter {
  void _drawEyes(Canvas canvas) {
    // SQUINTED — focused, determined expression
    final openFrac = (1.0 - blink * 0.3).clamp(0.3, 1.0);
    final h = 4.0 * openFrac;

    canvas.drawOval(
      Rect.fromCenter(center: const Offset(12, -20), width: 13, height: h),
      _f(Colors.white),
    );
    if (h > 0.8) {
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(12.5, -20), width: h * 0.85, height: h * 0.7),
        _f(_iris),
      );
    }

    // Heavy determined brow — the signature Happy look
    final brow = Path()
      ..moveTo(6, -25)
      ..quadraticBezierTo(12.5, -28, 19, -24);
    canvas.drawPath(brow, _s(_iris.withValues(alpha: 0.85), 2.1));

    // Energy sparkle on cheek
    canvas.drawCircle(
      const Offset(5, -14),
      2.8,
      Paint()
        ..color = _gold1.withValues(alpha: 0.35)
        ..style = PaintingStyle.fill,
    );
  }

  void _drawFace(Canvas canvas) {
    final blush = Paint()..color = _blush.withValues(alpha: 0.28)..style = PaintingStyle.fill;
    canvas.drawOval(Rect.fromCenter(center: const Offset(7, -9), width: 12, height: 7), blush);
    canvas.drawOval(Rect.fromCenter(center: const Offset(29, -10), width: 10, height: 6), blush);

    canvas.drawCircle(const Offset(33, -5), 1.3, _f(_line));

    // Slight confident smirk
    final mouth = Path()
      ..moveTo(27, -5)
      ..quadraticBezierTo(31, -3, 35, -5);
    canvas.drawPath(mouth, _s(_iris.withValues(alpha: 0.4), 1.5));

    if (mood == UnicornMood.thinking) {
      final dotPaint = _f(_maneA.withValues(alpha: 0.7 + sin(t * 2 * pi) * 0.3));
      for (int i = 0; i < 3; i++) {
        final delay = (t - i * 0.15).clamp(0.0, 1.0);
        final dotY = -46.0 - sin(delay * pi) * 5;
        canvas.drawCircle(Offset(-8.0 + i * 6, dotY), 2.2, dotPaint);
      }
    }
  }

  void _drawLightningSparkles(Canvas canvas) {
    for (int i = 0; i < 5; i++) {
      final angle = (i / 5.0) * 2 * pi + t * 1.5 * pi;
      final dist  = 40.0 + sin(t * 2 * pi + i * 0.8) * 8;
      final cx    = cos(angle) * dist;
      final cy    = sin(angle) * dist - 12;
      final s     = 4.0 + sin(t * 2 * pi + i) * 1.5;
      _drawLightningBolt(canvas, Offset(cx, cy), s, _gold1.withValues(alpha: sparkle * 0.85));
    }
  }

}
