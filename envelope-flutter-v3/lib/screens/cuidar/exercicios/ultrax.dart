import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../ui/unicorn/caminho_svg.dart';

/// Ultrax, o unicórnio treinador. Mexe a boca quando fala e fecha os olhos nas
/// aulas calmas. Só aparece no módulo Exercícios.
class Ultrax extends StatefulWidget {
  const Ultrax({super.key, this.falando = false, this.calmo = false, this.tamanho = 96});
  final bool falando, calmo;
  final double tamanho;

  @override
  State<Ultrax> createState() => _UltraxState();
}

class _UltraxState extends State<Ultrax> with SingleTickerProviderStateMixin {
  late final _anda = AnimationController(vsync: this, duration: const Duration(milliseconds: 3400));
  bool _quieto = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _quieto = MediaQuery.disableAnimationsOf(context);
    _ligar();
  }

  @override
  void didUpdateWidget(Ultrax a) {
    super.didUpdateWidget(a);
    _ligar();
  }

  /// Só se mexe enquanto fala: parado, não gasta bateria.
  void _ligar() {
    if (widget.falando && !_quieto) {
      if (!_anda.isAnimating) _anda.repeat();
    } else {
      _anda.stop();
      _anda.value = 0;
    }
  }

  @override
  void dispose() {
    _anda.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
        image: true,
        label: 'Ultrax, o unicórnio treinador',
        child: CustomPaint(size: Size(widget.tamanho, widget.tamanho * 230 / 220), painter: _Pintor(_anda, falando: widget.falando, calmo: widget.calmo)),
      );
}

String _oval(num x, num y, num rx, num ry) => 'M${x - rx} ${y}a$rx $ry 0 1 0 ${2 * rx} 0a$rx $ry 0 1 0 ${-2 * rx} 0z';
String _bola(num x, num y, num r) => _oval(x, y, r, r);
String _caixa(num x, num y, num w, num h, num r) =>
    'M${x + r} ${y}h${w - 2 * r}a$r $r 0 0 1 $r ${r}v${h - 2 * r}a$r $r 0 0 1 ${-r} ${r}h${-(w - 2 * r)}a$r $r 0 0 1 ${-r} ${-r}v${-(h - 2 * r)}a$r $r 0 0 1 $r ${-r}z';

/// (caminho, cor, traço). Traço 0 = preenchido.
typedef _T = (String, int, double);
const _azul = 0xFF2F7FD0, _azulClaro = 0xFF8EC1F2, _azulFundo = 0xFF14406F, _verde = 0xFFB7E04A, _folha = 0xFF7DB928, _laranja = 0xFFF28C28, _ouro = 0xFFF7B733, _preto = 0xFF1A2420;

final _sombra = <_T>[(_oval(104, 220, 74, 6), 0x1F1A2420, 0)];
const _rabo = <_T>[('M36 132C6 136 2 172 16 196c4-18 12-30 30-40z', _verde, 0), ('M34 140c-16 8-18 26-14 42 4-14 10-22 22-30z', _folha, 0)];
final _corpo = <_T>[
  (_caixa(52, 160, 24, 52, 10), 0xFF1C5FA8, 0), (_caixa(118, 160, 24, 52, 10), 0xFF1C5FA8, 0),
  ('M36 140c0-28 24-38 58-38 34 0 58 8 58 38s-22 42-58 42-58-12-58-42z', _azul, 0),
  (_caixa(38, 162, 25, 52, 10), _azul, 0), (_caixa(130, 162, 25, 52, 10), _azul, 0),
  (_caixa(37, 202, 27, 14, 6), _laranja, 0), (_caixa(52, 202, 25, 13, 6), 0xCCF28C28, 0),
  (_caixa(129, 202, 27, 14, 6), _laranja, 0), (_caixa(117, 202, 24, 13, 6), 0xCCF28C28, 0),
  (_caixa(38, 190, 25, 7, 0), 0xFFFFFFFF, 0), (_caixa(130, 190, 25, 7, 0), 0xFFFFFFFF, 0),
  ('M104 128c0-34 8-60 34-66l22 44c-8 22-18 34-30 42z', _azul, 0),
];
final _cabeca = <_T>[
  ('M104 44c-18 8-22 34-14 62 8-6 14-14 18-26 2 8 0 14-3 22 12-8 16-22 16-38z', _verde, 0),
  ('M104 50c-10 10-12 26-9 42 6-8 9-18 11-30z', _folha, 0),
  ('M118 34l-6-26 24 18z', _azul, 0), ('M119 28l-3-13 12 9z', _azulClaro, 0),
  ('M142 40L158 0l8 42z', _ouro, 0), ('M146 28l16 6M150 16l12 5', 0xFFD98E14, 3),
  ('M104 68c0-28 20-40 44-40 26 0 40 16 41 38 0 28-16 44-44 44-26 0-41-16-41-42z', _azul, 0),
  ('M160 74c0-12 12-18 26-18s24 8 24 20-10 20-25 20-25-8-25-22z', _azulClaro, 0), (_bola(201, 70, 3), _azulFundo, 0),
  ('M106 54c14-12 48-15 66-8l3 13c-20-8-52-6-68 7z', _laranja, 0),
  ('M106 56l-14 10 4 6 12-6zM106 60l-10 16 7 3 6-14z', 0xFFD9731A, 0),
  ('M138 62q12-6 24-1', _azulFundo, 4), (_oval(136, 92, 8, 5), 0x99F48FB1, 0),
];
final _olho = <_T>[(_oval(150, 76, 11, 12), 0xFFFFFFFF, 0), (_bola(153, 77, 6.5), _azulFundo, 0), (_bola(155, 74, 2.2), 0xFFFFFFFF, 0)];
const _fechado = <_T>[('M139 77q11 9 22 0', _azulFundo, 4)];
const _riso = <_T>[('M178 84q12 8 24 0', _azulFundo, 3)];
const _boca = <_T>[('M178 84q12 8 24 0q-4 10-12 10t-12-10z', 0xFF7A1F2B, 0)];
final _apito = <_T>[('M112 116q22 22 44-2', _preto, 3), (_bola(134, 132, 9), _ouro, 0), (_caixa(138, 124, 14, 8, 2), _ouro, 0), (_bola(134, 132, 3), _preto, 0)];

class _Pintor extends CustomPainter {
  _Pintor(this.a, {required this.falando, required this.calmo}) : super(repaint: a);
  final Animation<double> a;
  final bool falando, calmo;

  void _p(Canvas c, List<_T> l) {
    for (final (d, cor, traco) in l) {
      c.drawPath(
        caminhoSvg(d),
        Paint()
          ..color = Color(cor)
          ..style = traco > 0 ? PaintingStyle.stroke : PaintingStyle.fill
          ..strokeWidth = traco
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  void _girar(Canvas c, double x, double y, double graus, void Function() f) {
    c
      ..save()
      ..translate(x, y)
      ..rotate(graus * math.pi / 180)
      ..translate(-x, -y);
    f();
    c.restore();
  }

  @override
  void paint(Canvas c, Size s) {
    c.scale(s.width / 220, s.height / 230);
    final onda = (1 - math.cos(a.value * 2 * math.pi)) / 2;
    _p(c, _sombra);
    _girar(c, 40, 140, -3 * onda, () => _p(c, _rabo));
    _p(c, _corpo);
    _girar(c, 135, 110, -3 * onda, () {
      _p(c, _cabeca);
      _p(c, calmo ? _fechado : _olho);
      if (!falando) return _p(c, _riso);
      // A boca abre e fecha umas quatro vezes por segundo.
      final b = .25 + .85 * (1 - math.cos(a.value * 2 * math.pi * 13)) / 2;
      c
        ..save()
        ..translate(0, 84)
        ..scale(1, b)
        ..translate(0, -84);
      _p(c, _boca);
      c.restore();
    });
    _p(c, _apito);
  }

  @override
  bool shouldRepaint(_Pintor o) => o.falando != falando || o.calmo != calmo;
}
