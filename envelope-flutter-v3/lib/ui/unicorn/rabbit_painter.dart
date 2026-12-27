import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/providers/unicorn_team.dart' show UnicornMood;
import 'caminho_svg.dart';

/// O Rabbit, que cuida da mente. Desenho nosso, a partir da imagem escolhida
/// pela família. Humores: celebrate = feliz; thinking, sad e focus = ouvindo;
/// love = com sono; chaos = respirando de olhos fechados; o resto = calmo.
class RabbitPainter extends CustomPainter {
  RabbitPainter({required this.mood, required this.t, required this.blink});
  final UnicornMood mood;
  final double t, blink;

  static const _olho = Color(0xFF3A2620), _boca = Color(0xFF8F3A3A), _fio = Color(0x73B97A40), _traco = Color(0xFFA96C38);
  static const _pelo = RadialGradient(center: Alignment(-.16, -.4), radius: .95, colors: [Color(0xFFEFC08A), Color(0xFFDDA062), Color(0xFFC08147)], stops: [0, .6, 1]);
  static const _barriga = RadialGradient(center: Alignment(0, -.2), radius: .65, colors: [Color(0xFFFBEBD3), Color(0x00F0CFA3)]);
  static const _orelhaDentro = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFE7A79B), Color(0xFFD98B84)]);

  bool get _feliz => mood == UnicornMood.celebrate;
  bool get _sono => mood == UnicornMood.love;
  bool get _ouvindo => mood == UnicornMood.thinking || mood == UnicornMood.sad || mood == UnicornMood.focus;

  void _p(Canvas c, String d, {Color? cor, Gradient? tinta, double traco = 0}) {
    final caminho = caminhoSvg(d);
    c.drawPath(
        caminho,
        Paint()
          ..color = cor ?? Colors.black
          ..shader = tinta?.createShader(caminho.getBounds())
          ..style = traco > 0 ? PaintingStyle.stroke : PaintingStyle.fill
          ..strokeWidth = traco
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round);
  }

  void _oval(Canvas c, double x, double y, double rx, double ry, {Color? cor, Gradient? tinta}) =>
      _p(c, 'M${x - rx} ${y}a$rx $ry 0 1 0 ${2 * rx} 0a$rx $ry 0 1 0 ${-2 * rx} 0z', cor: cor, tinta: tinta);

  void _em(Canvas c, double x, double y, double graus, void Function() f, {double escala = 1}) {
    c
      ..save()
      ..translate(x, y)
      ..rotate(graus * math.pi / 180)
      ..scale(escala);
    f();
    c.restore();
  }

  void _girar(Canvas c, double x, double y, double graus, void Function() f) => _em(c, x, y, graus, () {
        c.translate(-x, -y);
        f();
      });

  /// Do lado esquerdo para o direito, com o meio em x = 100.
  void _par(Canvas c, void Function() f) {
    f();
    _espelho(c, f);
  }

  void _espelho(Canvas c, void Function() f) {
    c
      ..save()
      ..translate(200, 0)
      ..scale(-1, 1);
    f();
    c.restore();
  }

  void _pelos(Canvas c, List<(double, double, double, double)> l) =>
      _p(c, [for (final (x, y, a, b) in l) 'M$x ${y}q${a / 2} ${b * .2} $a $b'].join(), cor: _fio, traco: 1.6);

  static const _pintas = [(-.4, -.5, .2), (.3, -.65, .15), (.42, -.1, .22), (-.1, -.15, .17), (-.5, .15, .2), (.1, .35, .24), (-.25, .6, .16), (.48, .45, .14), (.02, -.9, .12)];

  void _ovo(Canvas c, double x, double y, double r, double graus, {required bool rosa}) => _em(c, x, y, graus, escala: r, () {
        _p(c, 'M0-1.25C.55-1.25 1-.35 1 .25A1 .95 0 0 1-1 .25C-1-.35-.55-1.25 0-1.25z', cor: rosa ? const Color(0xFFD9809F) : const Color(0xFFE3BC4B));
        _p(c, 'M-.05-1.18C.45-1.18 .88-.35 .86 .2A.9 .84 0 0 1-.94 .2C-.94-.35-.55-1.18-.05-1.18z', cor: rosa ? const Color(0xFFF3B6CB) : const Color(0xFFFBE48C));
        for (final (px, py, q) in _pintas) {
          _oval(c, px, py, q, q * .75, cor: const Color(0xDDFFFFFF));
        }
      });

  void _corpo(Canvas c) {
    _p(c, 'M66 142C48 166 42 200 50 226Q56 246 100 246T150 226C158 200 152 166 134 142z', tinta: _pelo);
    _oval(c, 100, 196, 38, 48, tinta: _barriga);
    _pelos(c, const [(56, 190, -3, 9), (60, 206, -3, 9), (54, 214, -2, 8), (144, 190, 3, 9), (140, 206, 3, 9), (90, 172, 1, 8), (110, 174, -1, 8), (100, 182, 0, 8), (84, 210, 1, 8), (116, 212, -1, 8)]);
    _par(c, () {
      _p(c, 'M66 162C58 178 64 196 82 204Q92 208 95 200Q96 192 88 188C80 182 78 174 82 164Q76 150 66 162z', tinta: _pelo);
      _p(c, 'M84 203v-5M89 204v-5', cor: _traco, traco: 1.6);
    });
  }

  void _orelha(Canvas c) {
    _p(c, 'M70 98C52 76 38 36 45 13Q50 1 63 11C84 30 98 62 101 94z', tinta: _pelo);
    _p(c, 'M75 88C60 68 48 38 52 21Q56 14 64 23C78 40 88 64 91 86z', tinta: _orelhaDentro);
  }

  void _cabeca(Canvas c) {
    final (e, d) = _ouvindo ? (4.0, 26.0) : _sono ? (-24.0, 24.0) : _feliz ? (3.0, -3.0) : (0.0, 0.0);
    final mexe = math.sin(t * 2 * math.pi) * 2;
    _girar(c, 82, 92, e - mexe, () => _orelha(c));
    _girar(c, 118, 92, d + mexe, () => _espelho(c, () => _orelha(c)));
    _p(c, 'M100 76C132 76 150 94 150 118C150 144 128 158 100 158S50 144 50 118C50 94 68 76 100 76z', tinta: _pelo);
    _pelos(c, const [(92, 82, 1, 8), (100, 79, 0, 9), (108, 82, -1, 8), (58, 126, -2, 8), (62, 138, 1, 8), (142, 126, 2, 8), (138, 138, -1, 8)]);
    _oval(c, 100, 135, 30, 21, tinta: _barriga);
    _par(c, () => _oval(c, 64, 132, 9, 6, cor: const Color(0x73EE8E86)));
    _olhos(c);
    _p(c, 'M93 127Q100 123 107 127Q106 134 100 135Q94 134 93 127z', cor: const Color(0xFFC9726B));
    if (_feliz) _p(c, 'M91 141Q100 145 109 141Q108 152 100 152T91 141z', cor: _boca);
    _p(c, 'M100 135v5M90 140Q95 145 100 140Q105 145 110 140', cor: _olho, traco: 2.2);
    _par(c, () => _p(c, 'M72 134L46 130M72 139L47 141', cor: const Color(0xD9FFFFFF), traco: 1.3));
  }

  void _olhos(Canvas c) {
    if (_feliz || _sono || mood == UnicornMood.chaos || blink > .5) {
      return _par(c, () => _p(c, _feliz ? 'M68 117q9-12 18 0' : 'M68 113q9 9 18 0', cor: _olho, traco: 3.6));
    }
    _par(c, () => _oval(c, 77, 113, 8.5, 10.5, cor: _olho));
    for (final x in const [74.5, 120.5]) {
      _oval(c, x, 108.5, 3.2, 3.2, cor: Colors.white);
      _oval(c, x + 5.5, 118, 1.5, 1.5, cor: const Color(0xB3FFFFFF));
    }
    if (_ouvindo) _par(c, () => _p(c, 'M68 98q8-6 16-7', cor: _traco, traco: 2.6));
  }

  @override
  void paint(Canvas c, Size s) {
    final e = math.min(s.width / 200, s.height / 262);
    c
      ..save()
      ..translate((s.width - 200 * e) / 2, s.height - 262 * e)
      ..scale(e);
    _oval(c, 100, 250, 84, 8, cor: const Color(0x1A1A2420));
    _corpo(c);
    _girar(c, 100, 150, _ouvindo ? -6 : 0, () => _cabeca(c));
    _ovo(c, 34, 226, 21, -24, rosa: false);
    _ovo(c, 166, 226, 21, 26, rosa: true);
    _ovo(c, 72, 232, 21, 10, rosa: true);
    _ovo(c, 122, 232, 22, -6, rosa: false);
    if (_sono) _p(c, 'M92 52h12l-12 14h12M106 27h9l-9 11h9', cor: const Color(0xFF6C5AA0), traco: 3.5);
    c.restore();
  }

  @override
  bool shouldRepaint(RabbitPainter o) => o.t != t || o.blink != blink || o.mood != mood;
}

/// Um ovo colorido: cada coisa boa guardada vira um.
class OvoColorido extends StatelessWidget {
  const OvoColorido({super.key, required this.rosa, this.tamanho = 40});
  final bool rosa;
  final double tamanho;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(child: CustomPaint(size: Size.square(tamanho), painter: _Ovo(rosa)));
}

class _Ovo extends CustomPainter {
  const _Ovo(this.rosa);
  final bool rosa;
  static final _mao = RabbitPainter(mood: UnicornMood.idle, t: 0, blink: 0);

  @override
  void paint(Canvas c, Size s) => _mao._ovo(c, s.width / 2, s.height * .54, s.width * .4, 0, rosa: rosa);

  @override
  bool shouldRepaint(_Ovo o) => o.rosa != rosa;
}
