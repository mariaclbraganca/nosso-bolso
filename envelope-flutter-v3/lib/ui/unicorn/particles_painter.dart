part of 'particle_system.dart';

// ── Painter ───────────────────────────────────────────────────────────────────

class _ParticlesPainter extends CustomPainter {
  final List<_Particle> particles;
  final double t;

  _ParticlesPainter({required this.particles, required this.t});

  @override
  void paint(Canvas canvas, Size size) {
    for (final p in particles) {
      final progress = (t * p.speedMult + p.phase) % 1.0;
      final y        = size.height * (1.0 - progress) - 20;
      final x        = (p.xBase + p.xAmplitude * sin(progress * 2 * pi)) * size.width;

      // Fade in (first 5%) and fade out (last 20%)
      final alpha = (progress < 0.05
              ? progress / 0.05
              : progress > 0.8
                  ? (1.0 - progress) / 0.2
                  : 1.0)
          .clamp(0.0, 1.0);

      final rotation = p.rot0 + progress * p.rotSpeed;

      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(rotation);
      _drawShape(canvas, p, alpha);
      canvas.restore();
    }
  }

  void _drawShape(Canvas canvas, _Particle p, double alpha) {
    final paint = Paint()
      ..color = p.color.withValues(alpha: alpha * 0.85)
      ..style = PaintingStyle.fill;

    switch (p.shapeType) {
      case 0:
        _drawStar(canvas, p.size, paint);
      case 1:
        _drawHeart(canvas, p.size, paint);
      case 2:
        _drawLightning(canvas, p.size, paint);
      default:
        _drawRect(canvas, p.size, paint);
    }
  }

  void _drawStar(Canvas canvas, double r, Paint p) {
    final path = Path();
    for (int i = 0; i < 4; i++) {
      final outerA = i * pi / 2 - pi / 4;
      final innerA = outerA + pi / 4;
      final ox = cos(outerA) * r;
      final oy = sin(outerA) * r;
      final ix = cos(innerA) * r * 0.35;
      final iy = sin(innerA) * r * 0.35;
      if (i == 0) { path.moveTo(ox, oy); } else { path.lineTo(ox, oy); }
      path.lineTo(ix, iy);
    }
    path.close();
    canvas.drawPath(path, p);
  }

  void _drawHeart(Canvas canvas, double r, Paint p) {
    final path = Path();
    path.moveTo(0, r * 0.3);
    path.cubicTo(-r, r * 0.1, -r, -r * 0.6, 0, -r * 0.2);
    path.cubicTo(r, -r * 0.6, r, r * 0.1, 0, r * 0.3);
    path.close();
    canvas.drawPath(path, p);
  }

  void _drawLightning(Canvas canvas, double s, Paint p) {
    final path = Path()
      ..moveTo(s * 0.2,   -s * 0.5)
      ..lineTo(-s * 0.1,  0)
      ..lineTo(s * 0.15,  0)
      ..lineTo(-s * 0.2,  s * 0.5)
      ..lineTo(s * 0.1,  -s * 0.05)
      ..lineTo(-s * 0.15, -s * 0.05)
      ..close();
    canvas.drawPath(path, p);
  }

  void _drawRect(Canvas canvas, double s, Paint p) {
    canvas.drawRect(
      Rect.fromCenter(center: Offset.zero, width: s * 0.55, height: s * 0.28),
      p,
    );
  }

  @override
  bool shouldRepaint(_ParticlesPainter old) => old.t != t;
}
