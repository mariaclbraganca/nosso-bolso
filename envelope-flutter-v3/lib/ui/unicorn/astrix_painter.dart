import 'package:flutter/material.dart';
import 'astrix_cabeca.dart';
import 'astrix_corpo.dart';
import 'astrix_efeitos.dart';
import 'astrix_pose.dart';

export 'astrix_pose.dart' show AstrixMood;

/// Desenha o Astrix, feito a partir da pelúcia da família, todo em código.
/// Área lógica de 120×140; use CustomPaint(size: Size(w, w * 1.16)).
/// `t` vai de 0 a 1 e repete (a animação fecha o ciclo em t = 1).
class AstrixPainter extends CustomPainter {
  AstrixPainter({required this.mood, required this.t, required this.blink, this.olhaDireita = false});

  final AstrixMood mood;
  final double t;
  final double blink;
  final bool olhaDireita;

  @override
  void paint(Canvas canvas, Size size) {
    final p = AstrixPose(mood, t, blink);
    canvas.save();
    canvas.scale(size.width / 120, size.height / 140);
    canvas.translate(63, 80);
    if (olhaDireita) canvas.scale(-1, 1);
    canvas.scale(0.88);

    // sombra no chão: encolhe quando ele pula
    final sombra = 1 + p.pulo / 30;
    canvas.drawOval(Rect.fromCenter(center: const Offset(8, 53), width: 70 * sombra, height: 8 * sombra),
        preenche(Colors.black.withValues(alpha: 0.10)));
    if (mood == AstrixMood.run) velocidade(canvas, t);

    canvas.translate(p.tremor, p.pulo);
    rabo(canvas, p);
    pernasDeLonge(canvas, p);
    corpo(canvas);
    pernasDePerto(canvas, p);
    asinha(canvas, p);

    canvas.save();
    canvas.translate(-14, -6);
    canvas.rotate(p.cabeca);
    canvas.translate(14, 6);
    pescoco(canvas);
    crina(canvas, p);
    cabeca(canvas, p);
    rosto(canvas, p);
    if (mood == AstrixMood.angry) fumaca(canvas, t);
    if (mood == AstrixMood.sad) lagrima(canvas, t);
    if (mood == AstrixMood.thinking) pensando(canvas, t);
    canvas.restore();

    if (mood == AstrixMood.celebrate) estrelas(canvas, t);
    canvas.restore();
  }

  @override
  bool shouldRepaint(AstrixPainter o) => o.t != t || o.blink != blink || o.mood != mood || o.olhaDireita != olhaDireita;
}
