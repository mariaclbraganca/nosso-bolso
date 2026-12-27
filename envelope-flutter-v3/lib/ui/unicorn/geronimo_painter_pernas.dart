part of 'geronimo_painter.dart';

/// Rabo e pernas.
extension _Pernas on GeronimoUnicornPainter {
  void _drawTail(Canvas canvas) {
    final wag = tailWag * 20; // extra waggy
    final tailColors = [_m1, _m2, _m3, _m4];
    for (int i = 0; i < 4; i++) {
      final color = tailColors[i];
      final oy    = i * 2.0;
      final path  = Path()
        ..moveTo(-26, 12 + oy)
        ..cubicTo(-42, 22 + oy, -50 + wag, 38 + oy, -40 + wag, 54 + oy);
      canvas.drawPath(path, _s(color, 4.5 - i * 0.5));
    }
  }

  void _drawBackLegs(Canvas canvas) {
    _drawLeg(canvas, -22, 30);
    _drawLeg(canvas, -10, 30);
  }

  void _drawFrontLegs(Canvas canvas) {
    final waveAngle = (mood == UnicornMood.wave || mood == UnicornMood.chaos)
        ? -sin(t * 2 * pi) * 0.7
        : 0.0;
    final waveAngle2 = mood == UnicornMood.chaos
        ? sin(t * 3 * pi + 1.2) * 0.4
        : 0.0;
    canvas.save();
    canvas.translate(14, 30);
    canvas.rotate(waveAngle);
    _legAt(canvas, -5, 0);
    canvas.restore();
    canvas.save();
    canvas.translate(4, 30);
    canvas.rotate(waveAngle2);
    _legAt(canvas, 0, 0);
    canvas.restore();
  }

  void _drawLeg(Canvas canvas, double x, double y) {
    canvas.save();
    canvas.translate(x, y);
    _legAt(canvas, 0, 0);
    canvas.restore();
  }

  void _legAt(Canvas canvas, double x, double y) {
    final leg = RRect.fromRectAndRadius(Rect.fromLTWH(x, y, 11, 24), const Radius.circular(5));
    canvas.drawRRect(leg, _f(_body));
    canvas.drawRRect(leg, _s(_line, 0.8));
    final hoof = RRect.fromRectAndRadius(Rect.fromLTWH(x, y + 18, 11, 8), const Radius.circular(4));
    canvas.drawRRect(hoof, _f(_hoof));
  }
}
