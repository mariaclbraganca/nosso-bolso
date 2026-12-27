import 'dart:math';
import 'package:flutter/material.dart';
import '../../core/providers/unicorn_team.dart';

part 'particles_painter.dart';


enum ParticleType { stars, hearts, lightning, confetti, teamBurst }

/// Returns the correct particle type for a given unicorn.
ParticleType particleTypeForUnicorn(UnicornType type) => switch (type) {
      UnicornType.astrix   => ParticleType.stars,
      UnicornType.sweet || UnicornType.raposa || UnicornType.rabbit => ParticleType.hearts,
      UnicornType.happy    => ParticleType.lightning,
      UnicornType.geronimo => ParticleType.confetti,
    };

// ── Particle data (immutable, computed positionally via animation t) ──────────

class _Particle {
  final double xBase;       // 0–1 normalised base x
  final double xAmplitude;  // horizontal sway amplitude (fraction of screen)
  final double phase;       // 0–1 start offset in animation cycle
  final double speedMult;   // speed relative to controller period
  final double size;
  final double rot0;        // initial rotation
  final double rotSpeed;    // radians per full cycle
  final Color color;
  final int shapeType;      // 0=star 1=heart 2=lightning 3=rect

  const _Particle({
    required this.xBase,
    required this.xAmplitude,
    required this.phase,
    required this.speedMult,
    required this.size,
    required this.rot0,
    required this.rotSpeed,
    required this.color,
    required this.shapeType,
  });
}

List<_Particle> _generate(ParticleType type, Random rng) {
  final count = type == ParticleType.teamBurst ? 48 : 24;
  return List.generate(count, (i) {
    final colors = _colors(type);
    final shapeType = switch (type) {
      ParticleType.stars     => 0,
      ParticleType.hearts    => 1,
      ParticleType.lightning => 2,
      ParticleType.confetti  => 3,
      ParticleType.teamBurst => i % 4,
    };
    return _Particle(
      xBase:      rng.nextDouble(),
      xAmplitude: 0.03 + rng.nextDouble() * 0.05,
      phase:      rng.nextDouble(),
      speedMult:  0.7 + rng.nextDouble() * 1.3,
      size:       5.0 + rng.nextDouble() * 10.0,
      rot0:       rng.nextDouble() * 2 * pi,
      rotSpeed:   (rng.nextDouble() - 0.5) * 4 * pi,
      color:      colors[rng.nextInt(colors.length)],
      shapeType:  shapeType,
    );
  });
}

List<Color> _colors(ParticleType type) => switch (type) {
      ParticleType.stars     => const [Color(0xFFAB47FF), Color(0xFF00C8FF), Color(0xFFFF4FA0), Color(0xFFFFD700)],
      ParticleType.hearts    => const [Color(0xFFFF8FAB), Color(0xFFCE93D8), Color(0xFFFFCC80), Color(0xFFFF4F91)],
      ParticleType.lightning => const [Color(0xFFFFCA28), Color(0xFFFF8F00), Color(0xFFFFF9C4), Colors.white],
      ParticleType.confetti  => const [Color(0xFFFF1744), Color(0xFFFF6D00), Color(0xFFFFEA00), Color(0xFF00E676), Color(0xFF2979FF), Color(0xFFD500F9)],
      ParticleType.teamBurst => const [Color(0xFFAB47FF), Color(0xFFFF8FAB), Color(0xFFFFCA28), Color(0xFFFF6D00), Color(0xFF00C8FF), Color(0xFFFF4FA0)],
    };

// ── Widget ────────────────────────────────────────────────────────────────────

/// Full-screen particle layer. Wrap with [IgnorePointer] / [Positioned.fill].
class FullScreenParticles extends StatefulWidget {
  final ParticleType type;

  const FullScreenParticles({super.key, required this.type});

  @override
  State<FullScreenParticles> createState() => _FullScreenParticlesState();
}

class _FullScreenParticlesState extends State<FullScreenParticles>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late List<_Particle> _particles;

  @override
  void initState() {
    super.initState();
    _ctrl      = AnimationController(vsync: this, duration: const Duration(seconds: 5))..repeat();
    _particles = _generate(widget.type, Random());
  }

  @override
  void didUpdateWidget(FullScreenParticles old) {
    super.didUpdateWidget(old);
    if (old.type != widget.type) _particles = _generate(widget.type, Random());
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (context, _) => CustomPaint(
          painter: _ParticlesPainter(particles: _particles, t: _ctrl.value),
          size: MediaQuery.of(context).size,
        ),
      ),
    );
  }
}
