part of 'unicorn.dart';

/// Balão de fala no estilo papel: cartão claro, borda fina, ponta voltada ao unicórnio.
class UnicornFala extends StatelessWidget {
  const UnicornFala({super.key, required this.type, required this.texto, this.maxWidth = 240});
  final UnicornType type;
  final String texto;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(maxWidth: maxWidth),
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
      decoration: BoxDecoration(
        color: NBColors.cartao,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(16),
          topRight: Radius.circular(16),
          bottomLeft: Radius.circular(16),
          bottomRight: Radius.circular(4),
        ),
        border: Border.all(color: NBColors.linha),
        boxShadow: const [BoxShadow(color: Color(0x1A1A2420), blurRadius: 16, offset: Offset(0, 6))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(type.nome.toUpperCase(), style: NBText.eyebrow.copyWith(color: type.acento)),
          const SizedBox(height: 2),
          Text(texto, style: NBText.corpo.copyWith(fontSize: 14, height: 20 / 14)),
        ],
      ),
    );
  }
}

/// Camada global: escuta [unicornTeamProvider] e [unicornTeamMomentProvider]
/// e mostra o unicórnio falando sobre qualquer tela.
class UnicornStage extends ConsumerStatefulWidget {
  const UnicornStage({super.key, required this.child});
  final Widget child;

  @override
  ConsumerState<UnicornStage> createState() => _UnicornStageState();
}

class _UnicornStageState extends ConsumerState<UnicornStage> with SingleTickerProviderStateMixin {
  late final AnimationController _fade =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 320));
  UnicornMessage? _msg;
  TeamMoment? _time;
  Timer? _timer;

  void _mostrar({UnicornMessage? msg, TeamMoment? time}) {
    _timer?.cancel();
    setState(() {
      _msg = msg;
      _time = time;
    });
    _fade.forward(from: 0);
    _timer = Timer(msg?.duration ?? time!.duration, _fechar);
  }

  void _fechar() {
    _timer?.cancel();
    _fade.reverse().then((_) {
      if (!mounted) return;
      setState(() {
        _msg = null;
        _time = null;
      });
      ref.read(unicornTeamProvider.notifier).state = null;
      ref.read(unicornTeamMomentProvider.notifier).state = null;
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _fade.dispose();
    super.dispose();
  }

  ParticleType _particulas() {
    if (_time != null) return ParticleType.teamBurst;
    final m = _msg!;
    if (m.mood != UnicornMood.celebrate && m.mood != UnicornMood.love) return ParticleType.stars;
    return particleTypeForUnicorn(m.type);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<UnicornMessage?>(unicornTeamProvider, (_, n) {
      if (n != null) _mostrar(msg: n);
    });
    ref.listen<TeamMoment?>(unicornTeamMomentProvider, (_, n) {
      if (n != null) _mostrar(time: n);
    });

    final ativo = _msg != null || _time != null;
    final comemora = _time != null || _msg?.mood == UnicornMood.celebrate || _msg?.mood == UnicornMood.love;
    final anim = CurvedAnimation(parent: _fade, curve: Curves.easeOut);
    final inferior = MediaQuery.paddingOf(context).bottom + 84;

    return Stack(
      children: [
        widget.child,
        if (ativo && comemora)
          Positioned.fill(
            child: IgnorePointer(child: FadeTransition(opacity: anim, child: FullScreenParticles(type: _particulas()))),
          ),
        if (_msg != null)
          Positioned(
            right: 12,
            bottom: inferior,
            child: FadeTransition(
              opacity: anim,
              child: SlideTransition(
                position: Tween(begin: const Offset(0, 0.2), end: Offset.zero).animate(anim),
                child: GestureDetector(
                  onTap: _fechar,
                  child: Material(
                    type: MaterialType.transparency,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(bottom: 36),
                          child: UnicornFala(type: _msg!.type, texto: _msg!.text, maxWidth: 220),
                        ),
                        UnicornWidget(type: _msg!.type, mood: _msg!.mood, size: 80),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        if (_time != null)
          Positioned(
            left: 12,
            right: 12,
            bottom: inferior,
            child: FadeTransition(
              opacity: anim,
              child: Material(
                type: MaterialType.transparency,
                child: _PainelTime(momento: _time!, onFechar: _fechar),
              ),
            ),
          ),
      ],
    );
  }
}
