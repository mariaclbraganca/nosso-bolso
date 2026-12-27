import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'astrix_painter.dart';
import 'boneco_visivel.dart';

/// Astrix animado sem parar: respira, pisca, corre, pula de alegria ou solta
/// fumaça pelo nariz, conforme o humor. Trocar o humor troca a animação.
class AstrixAnimado extends StatefulWidget {
  const AstrixAnimado({super.key, required this.mood, this.size = 120, this.animate = true, this.olhaDireita = false});

  final AstrixMood mood;
  final double size;
  final bool animate;
  final bool olhaDireita;

  @override
  State<AstrixAnimado> createState() => _AstrixAnimadoState();
}

class _AstrixAnimadoState extends State<AstrixAnimado> with TickerProviderStateMixin {
  late final AnimationController _ciclo =
      AnimationController(vsync: this, duration: _duracao(widget.mood));
  late final AnimationController _piscar = AnimationController(vsync: this, duration: const Duration(milliseconds: 140))
    ..addStatusListener((s) {
      if (s == AnimationStatus.completed) _piscar.reverse();
    });
  Timer? _timer;

  static Duration _duracao(AstrixMood m) => switch (m) {
        AstrixMood.run => const Duration(milliseconds: 1500),
        AstrixMood.angry => const Duration(milliseconds: 1800),
        AstrixMood.celebrate => const Duration(milliseconds: 1600),
        _ => const Duration(milliseconds: 3000),
      };

  @override
  void initState() {
    super.initState();
    if (widget.animate) {
      _ciclo.repeat();
      _agendarPiscada();
    }
  }

  @override
  void didUpdateWidget(AstrixAnimado old) {
    super.didUpdateWidget(old);
    if (old.mood != widget.mood) {
      _ciclo.duration = _duracao(widget.mood);
      if (widget.animate) _ciclo.repeat();
    }
  }

  void _agendarPiscada() {
    _timer = Timer(Duration(milliseconds: 2800 + Random().nextInt(2500)), () {
      if (!mounted) return;
      _piscar.forward(from: 0);
      _agendarPiscada();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _ciclo.dispose();
    _piscar.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => !BonecoVisivel.de(context) ? const SizedBox.shrink() : RepaintBoundary(
        child: AnimatedBuilder(
          animation: Listenable.merge([_ciclo, _piscar]),
          builder: (_, __) => CustomPaint(
            size: Size(widget.size, widget.size * 1.16),
            painter: AstrixPainter(
              mood: widget.mood,
              t: _ciclo.value,
              blink: _piscar.value,
              olhaDireita: widget.olhaDireita,
            ),
          ),
        ),
      );
}
