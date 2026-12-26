import 'dart:async';
import 'package:flutter/material.dart';
import '../../../ui/theme/nb_theme.dart';

/// A bola cresce ao puxar o ar e diminui ao soltar.
class BolaDeAr extends StatelessWidget {
  const BolaDeAr({super.key, required this.cheia, this.texto = '', this.altura = 260});
  final bool cheia;
  final String texto;
  final double altura;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: altura,
        child: Center(
          child: Stack(alignment: Alignment.center, children: [
            AnimatedScale(
              scale: cheia ? 2 : 1,
              duration: Duration(seconds: cheia ? 4 : 6),
              curve: Curves.easeInOut,
              child: Container(
                width: 110,
                height: 110,
                decoration: const BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [Color(0xFFBFD9F2), NBColors.lavandaClara])),
              ),
            ),
            Text(texto, style: NBText.valorCartao),
          ]),
        ),
      );
}

/// 40 segundos de respiração, dentro da entrevista.
class RespiraComigo extends StatefulWidget {
  const RespiraComigo({super.key, required this.aoFalar, required this.aoTerminar});
  final ValueChanged<String> aoFalar;
  final VoidCallback aoTerminar;

  @override
  State<RespiraComigo> createState() => _RespiraComigoState();
}

class _RespiraComigoState extends State<RespiraComigo> {
  Timer? _t;
  int _s = -1;

  void _comecar() {
    _passo();
    _t = Timer.periodic(const Duration(seconds: 1), (_) => _passo());
  }

  void _passo() {
    setState(() => _s++);
    if (_s >= 40) {
      _t?.cancel();
      return widget.aoTerminar();
    }
    if (_s % 10 == 0) widget.aoFalar('Puxe o ar');
    if (_s % 10 == 4) widget.aoFalar('Solte devagar');
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final puxa = _s >= 0 && _s % 10 < 4;
    return Column(children: [
      Semantics(
        liveRegion: true,
        child: Text(_s < 0 ? 'Solte os ombros' : puxa ? 'Puxe o ar pelo nariz' : 'Solte devagar pela boca', textAlign: TextAlign.center, style: NBText.secao),
      ),
      BolaDeAr(cheia: puxa),
      if (_s < 0)
        FilledButton(
          onPressed: _comecar,
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54), backgroundColor: NBColors.verde),
          child: const Text('Começar'),
        ),
    ]);
  }
}
