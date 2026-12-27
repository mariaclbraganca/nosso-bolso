part of 'happy_painter.dart';

/// Rabo e pernas.
extension _Pernas on HappyPainter {
  void _drawTail(Canvas canvas) {
    final wag = tailWag * 12;
    for (final (color, oy, width) in [
      (_maneA, 0.0, 4.8),
      (_maneB, 2.5, 4.0),
      (_maneC, -2.5, 3.4),
    ]) {
      final path = Path()
        ..moveTo(-26, 12 + oy)
        ..cubicTo(-40, 22 + oy, -46 + wag, 38 + oy, -38 + wag, 52 + oy);
      canvas.drawPath(path, _s(color, width));
    }
  }

  void _drawBackLegs(Canvas canvas) {
    _drawLeg(canvas, -22, 30);
    _drawLeg(canvas, -10, 30);
  }

  void _drawFrontLegs(Canvas canvas) {
    final waveAngle = mood == UnicornMood.wave ? -sin(t * 2 * pi) * 0.65 : 0.0;
    canvas.save();
    canvas.translate(14, 30);
    canvas.rotate(waveAngle);
    _legAt(canvas, -5, 0);
    canvas.restore();
    _drawLeg(canvas, 4, 30);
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
