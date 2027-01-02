import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:path_parsing/path_parsing.dart';
import '../../core/providers/unicorn_team.dart' show UnicornMood;
import '../../core/reino/ficha.dart';
import '../../core/reino/passeio.dart';
import '../../core/reino/pose.dart';
import '../../ui/theme/nb_theme.dart';
import '../../ui/unicorn/rabbit_painter.dart';
import '../../ui/unicorn/raposa_painter.dart';
import 'vila_arte.dart';

/// Caminho de um objeto de cena. Não guarda: a corda e a maçã mudam a cada quadro.
Path _caminho(String d) {
  final p = _Leitor();
  writeSvgPathDataToPath(d, p);
  return p.path;
}

class _Leitor extends PathProxy {
  final path = Path();
  @override
  void close() => path.close();
  @override
  void cubicTo(double x1, double y1, double x2, double y2, double x3, double y3) => path.cubicTo(x1, y1, x2, y2, x3, y3);
  @override
  void lineTo(double x, double y) => path.lineTo(x, y);
  @override
  void moveTo(double x, double y) => path.moveTo(x, y);
}

final _falas = <String, (TextPainter, TextPainter)>{};

/// Texto curto ao lado do guardião, com contorno branco para ler em cima do mapa.
void _fala(Canvas c, String texto, double x, double y, double tamanho, double alfa) {
  if (_falas.length > 60) _falas.clear();
  final (borda, letra) = _falas.putIfAbsent('$texto|${tamanho.toStringAsFixed(1)}', () {
    final base = NBText.rotulo.copyWith(fontSize: tamanho, height: 1, fontWeight: FontWeight.w800);
    TextPainter tp(TextStyle s) => TextPainter(text: TextSpan(text: texto, style: s), textDirection: TextDirection.ltr)..layout();
    final contorno = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeJoin = StrokeJoin.round
      ..color = Colors.white;
    return (tp(base.copyWith(foreground: contorno)), tp(base.copyWith(color: const Color(0xFF2E2A55))));
  });
  final em = Offset(x - letra.width / 2, y - letra.height * .8);
  if (alfa < 1) c.saveLayer(em & letra.size, Paint()..color = Color.fromRGBO(0, 0, 0, alfa.clamp(0, 1)));
  borda.paint(c, em);
  letra.paint(c, em);
  if (alfa < 1) c.restore();
}

void _peca(Canvas c, Peca p) {
  c.save();
  if (p.tx != 0 || p.ty != 0) c.translate(p.tx, p.ty);
  if (p.giro != 0) {
    c
      ..translate(p.gx, p.gy)
      ..rotate(p.giro * math.pi / 180)
      ..translate(-p.gx, -p.gy);
  }
  if (p.recorte != null) c.clipPath(_caminho(p.recorte!));
  final d = _caminho(p.d);
  if (p.cor != null) c.drawPath(d, Paint()..color = Color(p.cor!).withValues(alpha: p.alfa.clamp(0, 1)));
  if (p.linha != null) {
    c.drawPath(
        d,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = p.traco
          ..strokeCap = StrokeCap.round
          ..color = Color(p.linha!).withValues(alpha: p.alfa.clamp(0, 1)));
  }
  c.restore();
}

/// Pinta um guardião no mapa: sombra, luz, corpo (com as pernas), objetos da cena e fala.
void pintarGuardiao(Canvas c, VilaArte arte, Andante e, Pose o, List<double> pernas, double segundos) {
  final dados = guardioes[e.g]!, vira = dados.olha == 0 ? 1.0 : ((o.olha ?? e.olha) * dados.olha).toDouble();
  final alfa = o.alfa.clamp(0.0, 1.0);
  c.save();
  c.translate(e.x + o.dx, e.y + o.dy - o.pulo);
  c.drawOval(Rect.fromCenter(center: Offset(0, o.pulo), width: 42, height: 10), Paint()..color = Color.fromRGBO(0, 0, 0, .16 * alfa));
  if (o.auraA > 0) c.drawCircle(const Offset(0, -34), o.aura, Paint()..color = const Color(0xFFBFE9FF).withValues(alpha: o.auraA.clamp(0, 1)));
  if (alfa > 0) {
    c.save();
    c
      ..translate(0, -36)
      ..rotate(o.gira * math.pi / 180)
      ..translate(0, 36)
      ..scale(vira * o.sx, o.sy);
    if (alfa < 1) c.saveLayer(const Rect.fromLTWH(-70, -120, 140, 150), Paint()..color = Color.fromRGBO(0, 0, 0, alfa));
    pintarCorpo(c, arte, e.g, pernas, segundos);
    if (alfa < 1) c.restore();
    c.restore();
  }
  if (o.cena.isNotEmpty) {
    c.save();
    c.scale(vira, 1);
    for (final p in o.cena) {
      _peca(c, p);
    }
    c.restore();
  }
  if (o.fx.isNotEmpty && o.fxA > 0) _fala(c, o.fx, o.fxX, o.fxY + o.pulo, o.fxT, o.fxA);
  c.restore();
}

/// Só o corpo, num quadro de 78 por 78 com os pés em (0, 0).
void pintarCorpo(Canvas c, VilaArte arte, Guardiao g, List<double> pernas, double segundos) {
  final f = arte.figura(g);
  if (f != null) return f.pintar(c, pernas);
  c.save();
  c.translate(-39, -74);
  final t = (segundos / 2.4) % 1;
  (g == Guardiao.rabbit ? RabbitPainter(mood: UnicornMood.idle, t: t, blink: 0) : RaposaPainter(mood: UnicornMood.idle, t: t, blink: 0)).paint(c, const Size(78, 78));
  c.restore();
}
