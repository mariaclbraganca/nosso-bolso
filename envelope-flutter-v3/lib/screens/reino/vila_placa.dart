import 'package:flutter/material.dart';
import '../../core/reino/ficha.dart';
import '../../core/reino/mapa.dart';
import '../../ui/theme/nb_theme.dart';

/// A placa do castelo (nome e uma linha útil) e a área de toque do castelo inteiro.
class PlacaDoCastelo extends StatelessWidget {
  const PlacaDoCastelo(this.ficha, this.p, this.e, this.linha, {super.key, required this.onTap});
  final Ficha ficha;
  final Lugar p;

  /// Quantos pontos da tela vale cada ponto do mapa.
  final double e;
  final String linha;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final alto = 175 * p.tam + 52, dono = guardioes[ficha.guardiao]!.nome;
    return Positioned(
      left: (p.x - 68) * e,
      top: (p.y - 175 * p.tam) * e,
      width: 136 * e,
      height: alto * e,
      child: Semantics(
        button: true,
        label: '${ficha.nome}. ${linha.isEmpty ? '' : '$linha. '}Guardião: $dono.',
        excludeSemantics: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              width: 132 * e,
              height: 35 * e,
              margin: EdgeInsets.only(bottom: 2 * e),
              padding: EdgeInsets.symmetric(horizontal: 5 * e),
              decoration: BoxDecoration(color: const Color(0xF5FFFFFF), borderRadius: BorderRadius.circular(11 * e)),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                _linha(ficha.nome, 11.6, FontWeight.w800, const Color(0xFF2E2A55)),
                if (linha.isNotEmpty) _linha(linha, 9.8, FontWeight.w600, const Color(0xFF5C5880)),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  Widget _linha(String t, double tamanho, FontWeight peso, Color cor) => FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(t, maxLines: 1, textScaler: TextScaler.noScaling, style: NBText.rotulo.copyWith(fontSize: tamanho * e, height: 1.25, fontWeight: peso, color: cor)),
      );
}
