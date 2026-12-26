import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/cuidar/alimentos.dart' show itensDespensa, junta;
import '../../../core/providers/casa_provider.dart';
import '../../../ui/components/nb_components.dart';
import '../../../ui/theme/nb_theme.dart';
import '../../compras/despensa_screen.dart';

/// Só aparece quando falta algo na despensa.
class HomeListaMercado extends ConsumerWidget {
  const HomeListaMercado({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final falta = [for (final k in ref.watch(casaProvider).valueOrNull?.faltando ?? const <String>[]) if (itensDespensa[k] != null) itensDespensa[k]!];
    if (falta.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: NBSpacing.m),
      child: CartaoNB(
        onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const DespensaScreen())),
        child: Row(children: [
          const Icon(Icons.shopping_basket_outlined, color: NBColors.verde),
          const SizedBox(width: NBSpacing.m),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Lista do mercado', style: NBText.rotulo),
              Text(junta(falta.length > 4 ? [...falta.take(3), 'mais ${falta.length - 3}'] : falta), style: NBText.legenda),
            ]),
          ),
          const Icon(Icons.chevron_right_rounded, color: NBColors.verde),
        ]),
      ),
    );
  }
}
