import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../../core/cuidar/exercicio/corda.dart';
import '../../pecas/icone.dart';
import '../ultrax.dart';
import 'ceu_corda.dart';

enum GestoCorda { parado, marcha, pula, devagar }

/// O Ultrax pulando corda no lugar em que a pessoa está. Quem pediu menos
/// movimento no celular vê a cena parada.
class CenaCorda extends StatefulWidget {
  const CenaCorda({super.key, required this.lugar, required this.gesto, this.cor = 0, this.estrelas, this.altura = 300});
  final int lugar, cor;
  final GestoCorda gesto;

  /// Cada vez que sobe, uma estrela salta do Ultrax.
  final int? estrelas;
  final double altura;

  @override
  State<CenaCorda> createState() => _CenaCordaState();
}

class _CenaCordaState extends State<CenaCorda> with SingleTickerProviderStateMixin {
  late final _giro = AnimationController(vsync: this);
  var _quieto = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _quieto = MediaQuery.disableAnimationsOf(context);
    _ligar();
  }

  @override
  void didUpdateWidget(CenaCorda a) {
    super.didUpdateWidget(a);
    if (a.gesto != widget.gesto) _ligar();
  }

  void _ligar() {
    if (_quieto || widget.gesto == GestoCorda.parado) {
      _giro.stop();
      _giro.value = .5;
      return;
    }
    _giro.repeat(period: Duration(milliseconds: switch (widget.gesto) { GestoCorda.pula => 600, GestoCorda.devagar => 1200, _ => 1000 }));
  }

  double _tempo() => widget.gesto == GestoCorda.pula ? (_giro.lastElapsedDuration?.inMilliseconds ?? 0) / 1000 : 0;

  @override
  void dispose() {
    _giro.dispose();
    super.dispose();
  }

  bool get _comCorda => widget.gesto != GestoCorda.marcha;

  /// 1 = a corda está embaixo dos pés.
  double get _embaixo => math.cos(_giro.value * 2 * math.pi);

  @override
  Widget build(BuildContext context) => Semantics(
        image: true,
        label: 'Ultrax ${switch (widget.gesto) { GestoCorda.parado => 'com a corda', GestoCorda.marcha => 'marchando no lugar', _ => 'pulando corda' }}. Lugar: ${lugaresDaCorda[widget.lugar].nome}',
        excludeSemantics: true,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: SizedBox(
            height: widget.altura,
            child: Stack(fit: StackFit.expand, children: [
              CustomPaint(painter: CeuDaCorda(widget.lugar, _tempo, repaint: _giro)),
              if (_comCorda) CustomPaint(painter: _Corda(_giro, widget.cor, frente: false)),
              Align(
                alignment: Alignment.bottomCenter,
                child: AnimatedBuilder(
                  animation: _giro,
                  builder: (_, filho) {
                    final sobe = widget.gesto == GestoCorda.marcha ? 3 * _embaixo.abs() : 24 * math.pow(math.max(0, _embaixo), 1.4);
                    return Transform.translate(offset: Offset(0, -22 - sobe.toDouble()), child: Transform.rotate(angle: widget.gesto == GestoCorda.marcha ? .035 * _embaixo : 0, child: filho));
                  },
                  child: const Ultrax(tamanho: 128),
                ),
              ),
              if (_comCorda) CustomPaint(painter: _Corda(_giro, widget.cor, frente: true)),
              if ((widget.estrelas ?? 0) > 0 && !_quieto)
                Align(
                  alignment: const Alignment(0, .1),
                  child: TweenAnimationBuilder<double>(
                    key: ValueKey(widget.estrelas),
                    tween: Tween(begin: 0, end: 1),
                    duration: const Duration(milliseconds: 1100),
                    builder: (_, v, __) => Opacity(
                      opacity: (1 - v) * (v < .1 ? v * 10 : 1),
                      child: Transform.translate(offset: Offset(math.sin(v * 5) * 14, -130 * v), child: Transform.scale(scale: .8 + v, child: const Icone('estrela', tamanho: 40, cor: Color(0xFFF2B544)))),
                    ),
                  ),
                ),
            ]),
          ),
        ),
      );
}

/// Metade da volta passa por trás do Ultrax, metade pela frente.
class _Corda extends CustomPainter {
  _Corda(this.giro, this.cor, {required this.frente}) : super(repaint: giro);
  final Animation<double> giro;
  final int cor;
  final bool frente;

  @override
  void paint(Canvas c, Size z) {
    final a = giro.value * 2 * math.pi, naFrente = math.sin(a) <= 0;
    final meio = z.width / 2, chao = z.height - 24, y = chao - 58, b = math.cos(a), pino = Paint()
      ..color = const Color(0xFF6B4A2E)
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round;
    final e = Offset(meio - 84, y), d = Offset(meio + 84, y);
    if (frente) {
      c.drawLine(e, e.translate(12, 5), pino);
      c.drawLine(d, d.translate(-12, 5), pino);
    }
    if (naFrente != frente) return;
    final arco = y + (b > 0 ? 58 * b : 112 * b);
    final p = Path()
      ..moveTo(e.dx, e.dy)
      ..cubicTo(e.dx - 26, y + (arco - y) * 1.34, d.dx + 26, y + (arco - y) * 1.34, d.dx, d.dy);
    void traco(Color k, double g) => c.drawPath(p, Paint()..style = PaintingStyle.stroke..strokeCap = StrokeCap.round..strokeWidth = g..color = k);
    traco(const Color(0x991A2420), 7);
    traco(Color(lugaresDaCorda[cor].cor), 4.5);
  }

  @override
  bool shouldRepaint(_Corda o) => o.cor != cor || o.giro != giro;
}
