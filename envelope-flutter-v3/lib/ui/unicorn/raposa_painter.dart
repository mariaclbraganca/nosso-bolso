import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/providers/unicorn_team.dart' show UnicornMood;
import 'caminho_svg.dart';

/// A raposa que cuida da alimentação, do jejum e da saúde. Desenho nosso.
class RaposaPainter extends CustomPainter {
  RaposaPainter({required this.mood, required this.t, required this.blink, this.tailWag = 0});
  final UnicornMood mood;
  final double t, blink, tailWag;

  static const _laranja = Color(0xFFE8762C), _escuro = Color(0xFFC55A17), _creme = Color(0xFFFFF6EA), _meia = Color(0xFF3A2A26), _dentro = Color(0xFFF7C9A0), _rosa = Color(0x66F28B82);

  void _p(Canvas c, String d, Color cor, [double traco = 0]) => c.drawPath(
      caminhoSvg(d),
      Paint()
        ..color = cor
        ..style = traco > 0 ? PaintingStyle.stroke : PaintingStyle.fill
        ..strokeWidth = traco
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round);

  void _girar(Canvas c, double x, double y, double graus, void Function() f) {
    c
      ..save()
      ..translate(x, y)
      ..rotate(graus * math.pi / 180)
      ..translate(-x, -y);
    f();
    c.restore();
  }

  /// Desenha do lado esquerdo do rosto e espelha no direito (eixo x = 128).
  void _par(Canvas c, void Function() f) {
    f();
    c
      ..save()
      ..translate(256, 0)
      ..scale(-1, 1);
    f();
    c.restore();
  }

  void _rabo(Canvas c) {
    const d = 'M66 186C38 200 8 184 6 150C5 126 16 106 34 98C38 120 46 134 72 150z';
    _p(c, d, _laranja);
    c
      ..save()
      ..clipPath(caminhoSvg(d));
    _p(c, 'M0 90H60V126Q48 138 34 130Q20 140 0 132z', _meia);
    _p(c, 'M0 84H60V108Q46 122 34 113Q22 122 0 116z', _creme);
    c.restore();
    _p(c, d, _escuro, 2);
  }

  void _pata(Canvas c, double x, {bool longe = false}) {
    final cor = longe ? _escuro : _laranja;
    _p(c, 'M$x 172h21v40q0 8-8 8h-9q-6 0-6-8z', cor);
    _p(c, 'M${x - .5} 190q5 6 11 1q6 5 11-1v22q0 9-9 9h-9q-7 0-7-9z', longe ? const Color(0xFF2A1E1B) : _meia);
  }

  void _corpo(Canvas c) {
    _pata(c, 70, longe: true);
    _pata(c, 106, longe: true);
    const d = 'M46 170C46 140 72 128 104 128C134 128 150 142 150 168C150 192 128 202 98 202C66 202 46 194 46 170z';
    _p(c, d, _laranja);
    _p(c, d, _escuro, 2);
    _pata(c, 52);
    _pata(c, 124);
    _p(c, 'M98 122C94 144 101 162 109 172C113 168 116 169 119 178C123 171 127 171 130 178C134 169 137 168 142 169C149 158 150 146 147 136L146 122z', _creme);
  }

  void _orelha(Canvas c) {
    _p(c, 'M82 72C78 48 78 26 82 14Q85 8 91 12C104 20 114 32 120 46z', _laranja);
    _p(c, 'M78.500 40C79 28 80 20 82 14Q85 8 91 12C96 15 101 19 105 24C96 24 86 30 78.500 40z', _meia);
    _p(c, 'M90 60C87 46 87 36 90 27C98 32 105 40 109 50z', _dentro);
    _p(c, 'M82 72C78 48 78 26 82 14Q85 8 91 12C104 20 114 32 120 46', _escuro, 2);
  }

  void _cara(Canvas c) {
    _girar(c, 96, 56, math.sin(t * 2 * math.pi) * -2, () => _par(c, () => _orelha(c)));
    const rosto = 'M72 86C68 58 94 42 128 42C162 42 188 58 184 86C182 110 152 128 128 132C104 128 74 110 72 86z';
    _p(c, rosto, _laranja);
    _p(c, 'M72 88C82 90 90 100 104 98C114 96 118 90 122 84L128 77L134 84C138 90 142 96 152 98C166 100 174 90 184 88C182 112 152 128 128 132C104 128 74 112 72 88z', _creme);
    _p(c, rosto, _escuro, 2);
    _par(c, () => _p(c, 'M80 102a8 5 0 1 0 16 0a8 5 0 1 0-16 0z', _rosa));
  }

  void _olhos(Canvas c) {
    final feliz = mood == UnicornMood.celebrate || mood == UnicornMood.love;
    if (feliz || blink > .5) {
      return _par(c, () => _p(c, feliz ? 'M95 87q9-11 18 0' : 'M95 84q9 6 18 0', _meia, 4));
    }
    _par(c, () => _p(c, 'M95 84a9 10 0 1 0 18 0a9 10 0 1 0-18 0z', _meia));
    final dx = mood == UnicornMood.thinking ? 3 : 0;
    for (final x in [101 + dx, 149 + dx]) {
      _p(c, 'M$x 80a3.200 3.200 0 1 0 6.400 0a3.200 3.200 0 1 0-6.400 0z', Colors.white);
    }
    if (mood == UnicornMood.sad) _par(c, () => _p(c, 'M94 70q8-7 16-7', _escuro, 3.5));
    if (mood == UnicornMood.focus || mood == UnicornMood.thinking) _par(c, () => _p(c, 'M96 67q8-4 15-1', _escuro, 3.5));
  }

  void _focinho(Canvas c) {
    _p(c, 'M119 100Q128 95 137 100Q136 109 128 110Q120 109 119 100z', _meia);
    final aberta = mood == UnicornMood.celebrate || mood == UnicornMood.wave;
    if (aberta) _p(c, 'M118 114Q128 118 138 114Q137 126 128 126Q119 126 118 114z', const Color(0xFF9B3B3B));
    _p(c, mood == UnicornMood.sad ? 'M121 119Q128 113 135 119' : 'M128 110V114M117 113Q122 119 128 114Q134 119 139 113', _meia, 2.6);
  }

  @override
  void paint(Canvas c, Size s) {
    final e = math.min(s.width / 200, s.height / 232), sobe = math.sin(t * math.pi) * 2;
    c
      ..save()
      ..translate((s.width - 200 * e) / 2, s.height - 232 * e)
      ..scale(e);
    _p(c, 'M34 222a66 5 0 1 0 132 0a66 5 0 1 0-132 0z', const Color(0x1F1A2420));
    _girar(c, 64, 172, tailWag * 7, () => _rabo(c));
    _corpo(c);
    c.translate(0, -sobe);
    _girar(c, 128, 126, mood == UnicornMood.thinking ? 5 : mood == UnicornMood.love ? -4 : 0, () {
      _cara(c);
      _olhos(c);
      _focinho(c);
    });
    c.restore();
  }

  @override
  bool shouldRepaint(RaposaPainter o) => o.t != t || o.blink != blink || o.mood != mood || o.tailWag != tailWag;
}
