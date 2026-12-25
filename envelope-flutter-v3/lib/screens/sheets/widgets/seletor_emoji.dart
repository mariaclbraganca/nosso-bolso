import 'package:flutter/material.dart';
import '../../../ui/theme/nb_theme.dart';
import '../comum.dart';

const _emojis = ['📦', '🛒', '🏠', '🚗', '⛽', '💊', '🍔', '🎮', '💡', '🧼', '🎓', '✈️', '🐕', '🎵', '💄', '🏋️', '🎁', '💰'];

/// Ícone da categoria.
class SeletorEmoji extends StatelessWidget {
  const SeletorEmoji({super.key, required this.valor, required this.onEscolher});
  final String valor;
  final ValueChanged<String> onEscolher;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Rotulo('Ícone'),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final e in _emojis)
              InkWell(
                onTap: () => onEscolher(e),
                borderRadius: BorderRadius.circular(NBRadius.chip),
                child: Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: valor == e ? NBColors.verdeClaro : NBColors.afundado,
                    borderRadius: BorderRadius.circular(NBRadius.chip),
                    border: Border.all(color: valor == e ? NBColors.verde : Colors.transparent, width: 1.5),
                  ),
                  child: Text(e, style: const TextStyle(fontSize: 20)),
                ),
              ),
          ],
        ),
      ]);
}
