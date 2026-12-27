import 'package:flutter/material.dart';
import '../../ui/theme/nb_theme.dart';

/// Teclas grandes para um valor em reais: digita 1 2 9 0 e vira R$ 12,90.
class TecladoValor extends StatelessWidget {
  const TecladoValor({super.key, required this.centavos, required this.onMudar, required this.onVer, this.rotulo = 'Ver'});
  final int centavos;
  final ValueChanged<int> onMudar;
  final VoidCallback onVer;
  final String rotulo;

  @override
  Widget build(BuildContext context) => Column(children: [
        Semantics(
          liveRegion: true,
          child: Container(
            width: double.infinity,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(color: NBColors.cartao, borderRadius: BorderRadius.circular(16), border: Border.all(color: NBColors.linha, width: 1.5)),
            child: FittedBox(child: Text(brl(centavos / 100), style: NBText.saldo.copyWith(fontSize: 36))),
          ),
        ),
        const SizedBox(height: 8),
        for (final linha in const [['1', '2', '3'], ['4', '5', '6'], ['7', '8', '9'], ['Apagar', '0', '']])
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(children: [
              for (final (i, t) in linha.indexed) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(
                  child: SizedBox(
                    height: 56,
                    child: Material(
                      color: t.isEmpty ? NBColors.verde : NBColors.cartao,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: NBColors.linha, width: 1.5)),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () => t.isEmpty ? onVer() : _tecla(t),
                        child: Center(
                          child: FittedBox(
                            child: Text(t.isEmpty ? rotulo : t, style: NBText.corpo.copyWith(fontSize: t.length == 1 ? 24 : 17, fontWeight: FontWeight.w700, color: t.isEmpty ? Colors.white : NBColors.tinta)),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ]),
          ),
      ]);

  void _tecla(String t) {
    final v = t == 'Apagar' ? centavos ~/ 10 : centavos * 10 + int.parse(t);
    if (v <= 99999999) onMudar(v);
  }
}
