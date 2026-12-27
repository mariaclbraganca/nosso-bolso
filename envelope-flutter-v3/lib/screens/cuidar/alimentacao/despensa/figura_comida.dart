import 'dart:math';
import 'package:flutter/material.dart';
import '../../../../ui/unicorn/caminho_svg.dart';
import '../../pecas/pecas.dart';

/// Figuras simples das comidas, num quadro de 240 x 140. Desenho nosso.
class FiguraComida extends StatelessWidget {
  const FiguraComida(this.nome, {super.key});
  final String nome;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: CorCuidar.neutro, borderRadius: BorderRadius.circular(16)),
          child: AspectRatio(aspectRatio: 240 / 140, child: CustomPaint(painter: _Pintor(nome))),
        ),
      );
}

class _Pintor extends CustomPainter {
  _Pintor(this.nome);
  final String nome;
  late Canvas _c;

  static Paint _p(int cor) => Paint()..color = Color(cor < 0x1000000 ? 0xFF000000 | cor : cor);
  void _o(double x, double y, double a, double b, int cor, [double giro = 0]) {
    _c
      ..save()
      ..translate(x, y)
      ..rotate(giro * pi / 180)
      ..drawOval(Rect.fromCenter(center: Offset.zero, width: 2 * a, height: 2 * b), _p(cor))
      ..restore();
  }

  void _r(double x, double y, double w, double h, double q, int cor) => _c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(q)), _p(cor));
  void _d(String d, int cor, {double? traco}) {
    final p = _p(cor);
    if (traco != null) {
      p
        ..style = PaintingStyle.stroke
        ..strokeWidth = traco
        ..strokeCap = StrokeCap.round;
    }
    _c.drawPath(caminhoSvg(d), p);
  }

  void _prato() {
    _o(120, 82, 92, 52, 0xFFFFFF);
    _o(120, 80, 70, 38, 0xEAF1F6);
  }

  void _tomate(double x, double y) {
    _o(x, y, 9, 9, 0xD8432F);
    _o(x, y, 5, 5, 0xF08A73);
  }

  void _arroz(double x, double y) {
    _o(x, y, 28, 17, 0xFFFFFF);
    for (final (a, b) in const [(-12.0, -4.0), (0.0, -8.0), (10.0, -2.0), (-4.0, 3.0), (14.0, 6.0), (-16.0, 5.0)]) {
      _o(x + a, y + b, 5, 2, 0xD9DEE2, a * 4);
    }
  }

  void _batata(double x) {
    _o(x, 80, 32, 20, 0xC98F4E);
    _o(x, 76, 24, 11, 0xFBE9B0);
    _o(x, 74, 18, 7, 0xFFD257);
    _tomate(x, 72);
  }

  @override
  void paint(Canvas canvas, Size size) {
    _c = canvas;
    canvas.scale(size.width / 240);
    if (!const {'panela', 'pao', 'sopa', 'copo'}.contains(nome)) _prato();
    switch (nome) {
      case 'panela':
        _r(48, 58, 144, 66, 16, 0x4B6A78);
        _o(120, 60, 72, 20, 0x35505D);
        _o(120, 60, 63, 15, 0xA85B32);
        _r(28, 72, 24, 12, 6, 0x35505D);
        _r(188, 72, 24, 12, 6, 0x35505D);
        _r(78, 50, 22, 16, 5, 0x7B3B22);
        _r(126, 54, 24, 15, 5, 0x8A4428);
        _o(112, 64, 13, 8, 0xF0C766);
        _o(158, 58, 11, 6, 0xF08A2C);
        _o(94, 68, 8, 5, 0xF08A2C);
      case 'massa':
        for (var k = 0; k < 5; k++) {
          _d('M${72 + k * 5} ${86 - k * 3}q24-${28 - k * 3} 48 0t${44 - k * 3} 0', 0xEDBE58, traco: 6);
        }
        _o(120, 68, 28, 14, 0xC8412C);
        for (final (x, y) in const [(110.0, 65.0), (126.0, 69.0), (134.0, 62.0)]) {
          _o(x, y, 6, 6, 0x7B3B22);
        }
      case 'ovoArroz':
        _arroz(92, 74);
        _o(142, 72, 25, 17, 0xFFFDF6);
        _o(144, 71, 9, 9, 0xF2B02B);
        for (var k = 0; k < 4; k++) {
          _r(94 + k * 14, 94 + (k % 2) * 4, 12, 11, 3, 0xEE8A2C);
        }
      case 'frango':
        _arroz(88, 72);
        _o(140, 74, 32, 16, 0xD99A4E, -12);
        _r(122, 70, 34, 3, 1, 0x9C6428);
        _r(126, 78, 32, 3, 1, 0x9C6428);
        _o(104, 100, 20, 10, 0x5FA85B, -20);
        _o(118, 108, 18, 9, 0x7CC074, 25);
        _tomate(142, 102);
      case 'omelete':
        _d('M66 82a54 30 0 0 1 108 0q-54 26-108 0z', 0xF4C445);
        _d('M66 82q54 26 108 0', 0xD99A1E, traco: 4);
        _tomate(98, 74);
        _tomate(138, 72);
        _o(118, 70, 9, 5, 0xFFE9A6);
      case 'pao':
        _o(120, 122, 80, 9, 0x18000000);
        _r(56, 92, 128, 24, 10, 0xD79A55);
        _r(54, 82, 132, 12, 5, 0xFFDD70);
        _o(120, 80, 62, 9, 0xFFFDF6);
        _o(120, 78, 26, 6, 0xF2B02B);
        _r(56, 46, 128, 30, 14, 0xE2AA66);
        _r(56, 68, 128, 8, 4, 0xF6DDB5);
      case 'sopa':
        _d('M40 62h160q-6 60-80 60T40 62z', 0x2F7FB8);
        _o(120, 62, 80, 22, 0xFFFFFF);
        _o(120, 63, 70, 17, 0xF0B75A);
        for (final (x, y, f) in const [(86.0, 60.0, 0xEE8A2C), (112.0, 68.0, 0xF6E2A4), (138.0, 58.0, 0x5FA85B), (158.0, 66.0, 0xEE8A2C), (118.0, 54.0, 0xF6E2A4)]) {
          _r(x - 7, y - 5, 14, 10, 3, f);
        }
      case 'copo':
        _d('M84 30h72l-9 94q-1 6-7 6h-40q-6 0-7-6z', 0xFFFFFF);
        _d('M88 48h64l-7 74q-1 4-5 4h-40q-4 0-5-4z', 0xF7DFA0);
        _r(132, 8, 7, 60, 3, 0x0E6B57);
        _o(120, 48, 32, 6, 0xFFF0C6);
      case 'banana':
        for (var k = 0; k < 5; k++) {
          _o(82 + k * 18, 78 + (k % 2) * 8, 13, 13, 0xF4D35E);
          _o(82 + k * 18, 78 + (k % 2) * 8, 9, 9, 0xFFF3C4);
        }
        for (final (x, y) in const [(96.0, 70.0), (118.0, 88.0), (140.0, 72.0), (108.0, 80.0), (130.0, 82.0)]) {
          _o(x, y, 6, 3, 0xC99A55, x);
        }
      case 'batata':
        _batata(92);
        _batata(150);
      case 'maca':
        for (var k = 0; k < 4; k++) {
          _d('M${74 + k * 24} 96q-10-28 14-30q16 6 8 30z', 0xFFF1C9);
          _d('M${74 + k * 24} 96q-10-28 14-30q16 6 8 30z', 0xC93A32, traco: 5);
        }
    }
  }

  @override
  bool shouldRepaint(_Pintor o) => o.nome != nome;
}
