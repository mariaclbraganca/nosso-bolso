import 'package:flutter/material.dart';
import 'astrix_pose.dart';

/// Cabeça do Astrix: crina de tufos atrás, cabeça e focinho rosa, focinheira
/// turquesa, orelha, chifre turquesa e o rosto, que muda com o humor.
const ponto = Offset(-52, -15); // narina: de onde sai a fumaça

void crina(Canvas c, AstrixPose p) {
  final dx = p.crina * 6;
  final azul = Path()
    ..moveTo(-6, -44)
    ..quadraticBezierTo(10 + dx, -40, 10 + dx, -20)
    ..quadraticBezierTo(10 + dx, -2, 2 + dx * 0.5, 8)
    ..quadraticBezierTo(4, -14, -6, -30)
    ..close();
  c.drawPath(azul, preenche(AstrixCores.azul));
  void tufo(Color cor, Offset a, Offset ctrl, Offset b) {
    final t = Path()
      ..moveTo(a.dx, a.dy)
      ..quadraticBezierTo(ctrl.dx + dx, ctrl.dy, b.dx + dx, b.dy)
      ..quadraticBezierTo(ctrl.dx + dx * 0.5, ctrl.dy + 8, a.dx + 4, a.dy + 6)
      ..close();
    c.drawPath(t, preenche(cor));
  }

  tufo(AstrixCores.laranja, const Offset(-4, -36), const Offset(10, -42), const Offset(18, -30));
  tufo(AstrixCores.amarelo, const Offset(-12, -44), const Offset(2, -56), const Offset(14, -48));
  tufo(AstrixCores.rosaCrina, const Offset(-16, -46), const Offset(-12, -58), const Offset(-2, -56));
}

void cabeca(Canvas c, AstrixPose p) {
  c.drawOval(Rect.fromCenter(center: const Offset(-18, -24), width: 46, height: 42), preenche(AstrixCores.rosa));
  c.drawOval(Rect.fromCenter(center: const Offset(-40, -13), width: 30, height: 24), preenche(AstrixCores.rosa));
  // orelha
  final orelha = Path()
    ..moveTo(-12, -40)
    ..quadraticBezierTo(-9, -54, -5, -61)
    ..quadraticBezierTo(0, -52, 1, -40)
    ..close();
  c.drawPath(orelha, preenche(AstrixCores.rosa));
  final dentro = Path()
    ..moveTo(-9, -42)
    ..quadraticBezierTo(-7, -51, -5, -55)
    ..quadraticBezierTo(-2, -49, -2, -42)
    ..close();
  c.drawPath(dentro, preenche(AstrixCores.rosaClaro));
  _chifre(c);
  // focinheira turquesa
  final banda = Path()
    ..moveTo(-33, -25)
    ..quadraticBezierTo(-26, -13, -32, 0);
  c.drawPath(banda, traco(AstrixCores.turquesa, 6.5));
  c.drawPath(banda, traco(AstrixCores.turquesaClaro.withValues(alpha: 0.8), 1.4));
  c.drawCircle(ponto, 1.9, preenche(AstrixCores.rosaSombra));
  final corar = p.mood == AstrixMood.angry ? 0.75 : 0.45;
  c.drawOval(Rect.fromCenter(center: const Offset(-22, -10), width: 11, height: 6),
      preenche((p.mood == AstrixMood.angry ? const Color(0xFFE0202F) : AstrixCores.rosaClaro).withValues(alpha: corar)));
}

void _chifre(Canvas c) {
  final h = Path()
    ..moveTo(-31, -41)
    ..lineTo(-28, -73)
    ..lineTo(-17, -44)
    ..close();
  c.drawPath(
      h,
      Paint()
        ..shader = const LinearGradient(colors: [AstrixCores.turquesaClaro, AstrixCores.turquesa])
            .createShader(const Rect.fromLTWH(-31, -73, 14, 32)));
  c.save();
  c.clipPath(h);
  final faixa = traco(Colors.white.withValues(alpha: 0.5), 1.8)..strokeCap = StrokeCap.butt;
  for (final y in [-48.0, -57.0, -66.0]) {
    c.drawLine(Offset(-34, y + 3), Offset(-14, y - 2), faixa);
  }
  c.restore();
}

/// Olho e boca. Feliz: olho fechado em arco e sorriso aberto. Bravo:
/// pálpebra inclinada para o focinho e boca torta. Triste: pálpebra caída.
void rosto(Canvas c, AstrixPose p) {
  const olho = Offset(-20, -24);
  final m = p.mood;
  if (m == AstrixMood.celebrate) {
    final arco = Path()
      ..moveTo(olho.dx - 9, olho.dy + 2)
      ..quadraticBezierTo(olho.dx, olho.dy - 8, olho.dx + 9, olho.dy + 2);
    c.drawPath(arco, traco(AstrixCores.palpebra, 2.6));
  } else {
    final ab = (1 - p.blink).clamp(0.05, 1.0);
    c.drawOval(Rect.fromCenter(center: olho, width: 21, height: 16 * ab), preenche(Colors.white));
    if (ab > 0.3) {
      c.save();
      c.clipRect(Rect.fromCenter(center: olho, width: 21, height: 16 * ab));
      c.drawCircle(olho + const Offset(-4.5, 1), 6.2, preenche(AstrixCores.iris));
      c.drawCircle(olho + const Offset(-6, 1), 3.6, preenche(AstrixCores.tinta));
      c.drawCircle(olho + const Offset(-7.5, -0.5), 1.4, preenche(Colors.white));
      c.restore();
    }
    // pálpebra: o olhar meio sonolento da pelúcia; muda com o humor
    final (esq, dir) = switch (m) {
      AstrixMood.angry => (-1.0, -9.0),
      AstrixMood.sad => (-7.0, -1.0),
      AstrixMood.run => (-6.0, -6.0),
      _ => (-4.0, -4.0),
    };
    final topo = olho.dy - 9;
    final baixa = p.blink * 16;
    final lid = Path()
      ..moveTo(olho.dx - 12, topo)
      ..lineTo(olho.dx + 12, topo)
      ..lineTo(olho.dx + 12, olho.dy + dir + baixa)
      ..quadraticBezierTo(olho.dx, olho.dy - 6 + (esq + dir) / 2 + baixa, olho.dx - 12, olho.dy + esq + baixa)
      ..close();
    c.drawPath(lid, preenche(AstrixCores.rosa));
    final linha = Path()
      ..moveTo(olho.dx - 11, olho.dy + esq + baixa)
      ..quadraticBezierTo(olho.dx, olho.dy - 6 + (esq + dir) / 2 + baixa, olho.dx + 11, olho.dy + dir + baixa);
    c.drawPath(linha, traco(AstrixCores.palpebra, 2.4));
  }
  _boca(c, m);
}

void _boca(Canvas c, AstrixMood m) {
  switch (m) {
    case AstrixMood.celebrate || AstrixMood.wave:
      final s = Path()
        ..moveTo(-53, -6)
        ..quadraticBezierTo(-45, 6, -36, -5)
        ..close();
      c.drawPath(s, preenche(AstrixCores.palpebra));
      c.drawCircle(const Offset(-44, -0.5), 2.8, preenche(AstrixCores.rosaCrina));
    case AstrixMood.angry || AstrixMood.sad:
      final s = Path()
        ..moveTo(-51, -2)
        ..quadraticBezierTo(-45, -7, -39, -2);
      c.drawPath(s, traco(AstrixCores.palpebra, 2));
    case AstrixMood.run:
      c.drawOval(Rect.fromCenter(center: const Offset(-46, -3), width: 6, height: 5), preenche(AstrixCores.palpebra));
    case AstrixMood.idle || AstrixMood.thinking:
      final s = Path()
        ..moveTo(-51, -5)
        ..quadraticBezierTo(-45, -1, -40, -4);
      c.drawPath(s, traco(AstrixCores.palpebra.withValues(alpha: 0.7), 1.8));
  }
}
