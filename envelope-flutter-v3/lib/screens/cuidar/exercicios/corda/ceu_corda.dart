import 'dart:math' as math;
import 'package:flutter/material.dart';

const _ceus = <(int, int)>[
  (0xFFBFE3F5, 0xFFE9F6EC), (0xFFA9DBF2, 0xFFDFF3F0), (0xFFFFD9A8, 0xFFFFF1DC), (0xFF9CCBEA, 0xFFE3EEF7), (0xFF8EC5EE, 0xFFF3F8FD),
  (0xFF7FBCEB, 0xFFFCE8F0), (0xFF4F93D2, 0xFFBFDDF4), (0xFF1B2350, 0xFF4A3F86), (0xFF12183A, 0xFF33386B), (0xFF1A1238, 0xFF53307A),
];

/// O lugar da viagem. [tempo] em segundos faz a paisagem descer quando se pula.
class CeuDaCorda extends CustomPainter {
  CeuDaCorda(this.lugar, this.tempo, {super.repaint});
  final int lugar;
  final double Function() tempo;

  static void _nuvem(Canvas c, double x, double y, double s, [Color cor = const Color(0xE6FFFFFF)]) {
    final p = Paint()..color = cor;
    c.drawCircle(Offset(x, y), 16 * s, p);
    c.drawCircle(Offset(x + 20 * s, y - 8 * s), 20 * s, p);
    c.drawCircle(Offset(x + 42 * s, y), 15 * s, p);
    c.drawRRect(RRect.fromLTRBR(x - 14 * s, y, x + 56 * s, y + 16 * s, Radius.circular(9 * s)), p);
  }

  static void _estrela(Canvas c, Offset o, double r, Color cor) {
    final p = Path();
    for (var i = 0; i < 10; i++) {
      final a = -math.pi / 2 + i * math.pi / 5, d = i.isEven ? r : r * .45;
      i == 0 ? p.moveTo(o.dx + d * math.cos(a), o.dy + d * math.sin(a)) : p.lineTo(o.dx + d * math.cos(a), o.dy + d * math.sin(a));
    }
    c.drawPath(p..close(), Paint()..color = cor);
  }

  static void _arvore(Canvas c, double x, double base, double s) {
    c.drawRect(Rect.fromLTWH(x - 5 * s, base - 46 * s, 10 * s, 46 * s), Paint()..color = const Color(0xFF8A5A34));
    final f = Paint()..color = const Color(0xFF5BA552);
    c.drawCircle(Offset(x, base - 68 * s), 28 * s, f);
    c.drawCircle(Offset(x - 18 * s, base - 52 * s), 19 * s, f);
    c.drawCircle(Offset(x + 18 * s, base - 52 * s), 19 * s, f);
  }

  @override
  void paint(Canvas c, Size z) {
    final w = z.width, h = z.height, chao = h - 34, t = tempo(), quadro = Offset.zero & z;
    final (cima, baixo) = _ceus[lugar];
    c.drawRect(quadro, Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(cima), Color(baixo)]).createShader(quadro));
    double desce(double y, double v) => (y + t * v) % (h + 60) - 30;

    if (lugar >= 7) {
      for (var i = 0; i < 26; i++) {
        c.drawCircle(Offset((i * 97.0) % w, desce((i * 53.0) % h, 5 + i % 3 * 3)), 1 + i % 3 * .7, Paint()..color = Colors.white.withValues(alpha: .8));
      }
    } else {
      if (lugar < 5) c.drawCircle(Offset(w - 46, 50), 22, Paint()..color = const Color(0xFFFFD66B));
      for (var i = 0; i < 4; i++) {
        _nuvem(c, (i * 131.0 + 14) % (w - 50), desce(30 + i * 88, 9 + i * 2), .6 + i % 2 * .3);
      }
    }
    switch (lugar) {
      case 0:
        c.drawRect(Rect.fromLTWH(18, chao - 74, 84, 74), Paint()..color = const Color(0xFFFFF4DF));
        c.drawPath(Path()..moveTo(8, chao - 74)..lineTo(60, chao - 116)..lineTo(112, chao - 74)..close(), Paint()..color = const Color(0xFFC96A4A));
        c.drawRect(Rect.fromLTWH(50, chao - 40, 22, 40), Paint()..color = const Color(0xFF8A5A34));
        _arvore(c, w - 44, chao, 1);
      case 1:
        _arvore(c, 34, chao + 40, 1.5);
        _arvore(c, w - 34, chao + 60, 1.7);
      case 2:
        for (var i = 0; i < 3; i++) {
          c.drawRect(Rect.fromLTWH(6 + i * (w - 60) / 2, chao - 30 - i % 2 * 22, 48, 80), Paint()..color = const Color(0x66A8674A));
        }
      case 3:
        final m = Paint()..color = const Color(0xFF7FA08A), n = Paint()..color = const Color(0xFFA9C2B0);
        c.drawPath(Path()..moveTo(-20, h)..lineTo(w * .26, chao - 130)..lineTo(w * .62, h)..close(), n);
        c.drawPath(Path()..moveTo(w * .45, h)..lineTo(w * .8, chao - 100)..lineTo(w + 40, h)..close(), m);
      case 5:
        const cores = [0xFFE86A6A, 0xFFF5A65B, 0xFFF7DC6A, 0xFF7CC98A, 0xFF6FA8E8, 0xFFA98BE0];
        for (final (i, k) in cores.indexed) {
          c.drawCircle(Offset(w / 2, chao + 20), w * .56 - i * 10, Paint()..style = PaintingStyle.stroke..strokeWidth = 10..color = Color(k).withValues(alpha: .75));
        }
      case 6:
        final x = (t * 14 + 130) % (w + 160) - 90, p = Paint()..color = Colors.white, a = Paint()..color = const Color(0xFFD9534A);
        c.drawRRect(RRect.fromLTRBR(x, 74, x + 84, 98, const Radius.circular(12)), p);
        c.drawPath(Path()..moveTo(x + 4, 80)..lineTo(x - 10, 56)..lineTo(x + 18, 76)..close(), a);
        c.drawPath(Path()..moveTo(x + 34, 90)..lineTo(x + 22, 116)..lineTo(x + 56, 92)..close(), a);
      case 7:
        for (var i = 0; i < 7; i++) {
          _estrela(c, Offset((i * 71.0 + 24) % w, desce(24 + i * 47, 12)), 7 + i % 3 * 3, const Color(0xFFFFD66B));
        }
      case 8:
        c.drawCircle(Offset(w - 62, 62), 30, Paint()..color = const Color(0xFF6FB1E8));
        c.drawCircle(Offset(w - 72, 56), 11, Paint()..color = const Color(0xFF6DBB7A));
      case 9:
        c.save();
        c.translate(68, 70);
        c.rotate(-.35);
        c.drawCircle(Offset.zero, 30, Paint()..color = const Color(0xFFE8B96A));
        c.drawOval(Rect.fromCenter(center: Offset.zero, width: 104, height: 24), Paint()..style = PaintingStyle.stroke..strokeWidth = 6..color = const Color(0xFFF6DDA8));
        c.restore();
    }
    // Onde o Ultrax pisa.
    if (lugar >= 4 && lugar <= 7) {
      for (var i = 0; i < 5; i++) {
        _nuvem(c, -10 + i * w / 4.6, chao + 14, 1.2, Colors.white);
      }
    } else {
      final cor = switch (lugar) { 2 => 0xFFB85C40, 3 => 0xFF5E8A6C, 8 => 0xFFC9CED8, 9 => 0xFFD9A860, _ => 0xFF7DBF6E };
      c.drawOval(Rect.fromLTRB(-40, chao - 8, w + 40, chao + 90), Paint()..color = Color(cor));
      if (lugar == 8) {
        for (final (x, r) in const [(.14, 9.0), (.8, 12.0), (.9, 6.0)]) {
          c.drawOval(Rect.fromCenter(center: Offset(w * x, chao + 16), width: r * 3, height: r), Paint()..color = const Color(0xFFAEB5C2));
        }
      }
    }
  }

  @override
  bool shouldRepaint(CeuDaCorda o) => o.lugar != lugar;
}
