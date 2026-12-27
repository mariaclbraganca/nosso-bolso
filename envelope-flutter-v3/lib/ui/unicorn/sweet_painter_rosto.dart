part of 'sweet_painter.dart';

/// Olhos, rosto e brilhos.
extension _Rosto on SweetPainter {
  void _drawEyes(Canvas canvas) {
    final openFrac = (1.0 - blink).clamp(0.05, 1.0);
    // BIG round eyes — Sweet's signature look
    final h = 12.0 * openFrac;

    canvas.drawOval(
      Rect.fromCenter(center: const Offset(12, -20), width: 14, height: h),
      _f(Colors.white),
    );

    if (h > 2.0) {
      if (mood == UnicornMood.love && h > 4.0) {
        // Heart-shaped pupils
        canvas.drawPath(_heartPath(const Offset(12.5, -20.5), h * 0.38), _f(_iris));
      } else {
        canvas.drawCircle(const Offset(12.5, -19.5), h * 0.38, _f(_iris));
        // Double highlight — anime style
        canvas.drawCircle(const Offset(14.5, -21.5), 1.6, _f(Colors.white));
        canvas.drawCircle(const Offset(11.0, -22.0), 0.9, _f(Colors.white.withValues(alpha: 0.7)));
      }
    }

    // Long prominent eyelashes
    final lash = _s(_iris.withValues(alpha: 0.8), 1.2);
    canvas.drawLine(const Offset(6, -27),  const Offset(4.5, -31),  lash);
    canvas.drawLine(const Offset(9, -28),  const Offset(8.5, -32),  lash);
    canvas.drawLine(const Offset(12, -28), const Offset(12, -32.5), lash);
    canvas.drawLine(const Offset(15, -27), const Offset(15.5, -31), lash);
    canvas.drawLine(const Offset(18, -26), const Offset(19.5, -29), lash);

    if (mood == UnicornMood.sad) {
      final lid = Path()
        ..moveTo(7, -22)
        ..quadraticBezierTo(12, -18, 17, -22);
      canvas.drawPath(lid, _s(_line, 1.4));
    }
  }

  void _drawFace(Canvas canvas) {
    // Large heart-shaped blush cheeks
    canvas.drawPath(_heartPath(const Offset(6, -8), 6.5), _f(_blush.withValues(alpha: 0.28)));
    canvas.drawPath(_heartPath(const Offset(30, -9), 5.5), _f(_blush.withValues(alpha: 0.25)));

    // Nostril
    canvas.drawCircle(const Offset(34, -5), 1.3, _f(_line));

    // Gentle wide smile
    final mouth = Path();
    if (mood == UnicornMood.sad) {
      mouth.moveTo(27, -3);
      mouth.quadraticBezierTo(31, -6, 35, -3);
    } else {
      mouth.moveTo(26, -5);
      mouth.quadraticBezierTo(31, -1, 36, -5);
    }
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

  void _drawHeartSparkles(Canvas canvas) {
    for (int i = 0; i < 6; i++) {
      final angle = (i / 6.0) * 2 * pi + t * pi;
      final dist  = 42.0 + sin(t * 2 * pi + i * 1.1) * 8;
      final cx    = cos(angle) * dist;
      final cy    = sin(angle) * dist - 12;
      final r     = 2.5 + sin(t * 2 * pi * 1.3 + i) * 1.0;
      final color = i % 2 == 0 ? _maneA : _horn1;
      canvas.drawPath(_heartPath(Offset(cx, cy), r), _f(color.withValues(alpha: sparkle * 0.9)));
    }
  }

  Path _heartPath(Offset c, double r) {
    final p = Path();
    p.moveTo(c.dx, c.dy + r * 0.3);
    p.cubicTo(c.dx - r, c.dy + r * 0.1, c.dx - r, c.dy - r * 0.6, c.dx, c.dy - r * 0.2);
    p.cubicTo(c.dx + r, c.dy - r * 0.6, c.dx + r, c.dy + r * 0.1, c.dx, c.dy + r * 0.3);
    p.close();
    return p;
  }

}
