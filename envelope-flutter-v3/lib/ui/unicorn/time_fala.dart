import 'dart:math';
import 'package:flutter/material.dart';
import '../../core/plano/falas.dart' show Fala;
import '../theme/nb_theme.dart';
import 'unicorn.dart';

/// O time conversando na tela: uma fala por vez, e tocar (no unicórnio ou em
/// "Ouvir…") passa a palavra para o próximo.
class TimeFala extends StatefulWidget {
  const TimeFala({super.key, required this.falas});
  final List<Fala> falas;

  @override
  State<TimeFala> createState() => _TimeFalaState();
}

class _TimeFalaState extends State<TimeFala> with SingleTickerProviderStateMixin {
  late final _pulo = AnimationController(vsync: this, duration: const Duration(milliseconds: 420));
  var _vez = 0;

  @override
  void dispose() {
    _pulo.dispose();
    super.dispose();
  }

  void _proxima() {
    setState(() => _vez++);
    _pulo.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final falas = widget.falas;
    if (falas.isEmpty) return const SizedBox.shrink();
    final i = _vez % falas.length, f = falas[i], ultima = i == falas.length - 1;
    final proximo = falas[(i + 1) % falas.length].quem;
    final rotulo = ultima ? 'Voltar ao começo' : (proximo == f.quem ? 'Ouvir mais' : 'Ouvir ${proximo.nome}');
    return Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
      Semantics(
        button: falas.length > 1,
        label: '${f.quem.nome}: ouvir outra dica',
        excludeSemantics: true,
        child: GestureDetector(
          onTap: falas.length > 1 ? _proxima : null,
          child: AnimatedBuilder(
            animation: _pulo,
            builder: (_, filho) => Transform.translate(offset: Offset(0, -12 * sin(_pulo.value * pi)), child: filho),
            child: UnicornWidget(key: ValueKey((f.quem, f.humor)), type: f.quem, mood: f.humor, size: 84),
          ),
        ),
      ),
      const SizedBox(width: NBSpacing.s),
      Expanded(
        child: BalaoFala(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Semantics(
              liveRegion: true,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(f.quem.nome, style: NBText.rotulo.copyWith(color: f.quem.acento)),
                const SizedBox(height: 2),
                Text(f.texto, style: NBText.corpo.copyWith(fontSize: 14, height: 1.4)),
              ]),
            ),
            if (falas.length > 1)
              TextButton(
                onPressed: _proxima,
                style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(48, 40)),
                child: Text(rotulo),
              ),
          ]),
        ),
      ),
    ]);
  }
}

/// Balão da fala: ponta virada para o unicórnio.
class BalaoFala extends StatelessWidget {
  const BalaoFala({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
        decoration: BoxDecoration(
          color: NBColors.cartao,
          border: Border.all(color: NBColors.linha),
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(16),
            topRight: Radius.circular(16),
            bottomRight: Radius.circular(16),
            bottomLeft: Radius.circular(4),
          ),
        ),
        child: child,
      );
}
