import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/unicorn_team.dart';
import '../theme/nb_theme.dart';
import 'astrix_animado.dart';
import 'astrix_painter.dart';
import 'geronimo_painter.dart';
import 'happy_painter.dart';
import 'boneco_visivel.dart';
import 'particle_system.dart';
import 'rabbit_painter.dart';
import 'raposa_painter.dart';
import 'sweet_painter.dart';

export '../../core/providers/unicorn_team.dart' show UnicornType, UnicornMood, UnicornTrigger;

part 'unicorn_fala.dart';
part 'unicorn_painel_time.dart';


extension UnicornPersona on UnicornType {
  String get nome => switch (this) {
        UnicornType.astrix => 'Astrix',
        UnicornType.sweet => 'Sweet',
        UnicornType.happy => 'Happy',
        UnicornType.geronimo => 'Geronimo',
        UnicornType.raposa => 'Raposa',
        UnicornType.rabbit => 'Rabbit',
      };

  Color get acento => switch (this) {
        UnicornType.astrix => const Color(0xFFC93478),
        UnicornType.sweet => const Color(0xFFC2456A),
        UnicornType.happy => NBColors.ambarTexto,
        UnicornType.geronimo => const Color(0xFFC25400),
        UnicornType.raposa => const Color(0xFFB24A0C),
        UnicornType.rabbit => const Color(0xFF8A5525),
      };
}

class UnicornWidget extends StatefulWidget {
  const UnicornWidget({
    super.key,
    required this.type,
    this.size = 120,
    this.mood = UnicornMood.idle,
    this.animate = true,
  });

  final UnicornType type;
  final double size;
  final UnicornMood mood;
  final bool animate;

  @override
  State<UnicornWidget> createState() => _UnicornWidgetState();
}

class _UnicornWidgetState extends State<UnicornWidget> with TickerProviderStateMixin {
  late final AnimationController _idle;
  late final AnimationController _blink;
  late final AnimationController _enter;
  Timer? _blinkTimer;

  @override
  void initState() {
    super.initState();
    _idle = AnimationController(vsync: this, duration: const Duration(seconds: 3));
    _blink = AnimationController(vsync: this, duration: const Duration(milliseconds: 150))
      ..addStatusListener((s) {
        if (s == AnimationStatus.completed) _blink.reverse();
      });
    _enter = AnimationController(vsync: this, duration: const Duration(milliseconds: 400))..forward();
    if (widget.animate) {
      _idle.repeat(reverse: true);
      _agendarPiscada();
    }
  }

  void _agendarPiscada() {
    _blinkTimer = Timer(Duration(milliseconds: 3500 + Random().nextInt(2000)), () {
      if (!mounted) return;
      _blink.forward();
      _agendarPiscada();
    });
  }

  @override
  void dispose() {
    _blinkTimer?.cancel();
    _idle.dispose();
    _blink.dispose();
    _enter.dispose();
    super.dispose();
  }

  static AstrixMood _astrixMood(UnicornMood m) => switch (m) {
        UnicornMood.celebrate || UnicornMood.love => AstrixMood.celebrate,
        UnicornMood.chaos => AstrixMood.angry,
        UnicornMood.wave => AstrixMood.wave,
        UnicornMood.thinking || UnicornMood.focus => AstrixMood.thinking,
        UnicornMood.sad => AstrixMood.sad,
        UnicornMood.idle => AstrixMood.idle,
      };

  CustomPainter _painter(double t, double blink) {
    final wag = sin(t * 2 * pi) * 0.8;
    final celebra = widget.mood == UnicornMood.celebrate || widget.mood == UnicornMood.love;
    final sparkle = celebra ? t : 0.0;
    return switch (widget.type) {
      UnicornType.astrix =>
        AstrixPainter(mood: _astrixMood(widget.mood), t: t, blink: blink),
      UnicornType.sweet => SweetPainter(mood: widget.mood, t: t, blink: blink, tailWag: wag, sparkle: sparkle),
      UnicornType.happy => HappyPainter(mood: widget.mood, t: t, blink: blink, tailWag: wag, sparkle: sparkle),
      UnicornType.geronimo =>
        GeronimoUnicornPainter(mood: widget.mood, t: t, blink: blink, tailWag: wag, sparkle: sparkle),
      UnicornType.raposa => RaposaPainter(mood: widget.mood, t: t, blink: blink, tailWag: wag),
      UnicornType.rabbit => RabbitPainter(mood: widget.mood, t: t, blink: blink),
    };
  }

  @override
  Widget build(BuildContext context) {
    if (!BonecoVisivel.de(context)) return const SizedBox.shrink();
    final h = widget.size * 1.16;
    final enter = CurvedAnimation(parent: _enter, curve: Curves.easeOut);
    return Semantics(
      label: widget.type == UnicornType.raposa || widget.type == UnicornType.rabbit ? widget.type.nome : 'Unicórnio ${widget.type.nome}',
      child: FadeTransition(
        opacity: enter,
        child: SlideTransition(
          position: Tween(begin: const Offset(0, 0.15), end: Offset.zero).animate(enter),
          child: AnimatedBuilder(
            animation: Listenable.merge([_idle, _blink]),
            builder: (_, __) => widget.type == UnicornType.astrix
                ? AstrixAnimado(mood: _astrixMood(widget.mood), size: widget.size, animate: widget.animate)
                : Transform.scale(
                    scale: 1 + Curves.easeInOut.transform(_idle.value) * 0.025,
                    child: CustomPaint(size: Size(widget.size, h), painter: _painter(_idle.value, _blink.value)),
                  ),
          ),
        ),
      ),
    );
  }
}
