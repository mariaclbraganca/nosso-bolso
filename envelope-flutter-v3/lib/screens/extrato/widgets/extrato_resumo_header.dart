import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/resumo_mes_provider.dart';
import '../../../ui/theme/nb_theme.dart';

/// Resumo do mês: Ganho, Gasto (compras + contas pagas) e Sobrando.
class ExtratoResumoHeader extends ConsumerWidget {
  const ExtratoResumoHeader({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = ref.watch(resumoMesProvider);
    Widget coluna(String titulo, double valor, Color cor) => Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Column(children: [
              Text(titulo, style: NBText.legenda),
              const SizedBox(height: 2),
              FittedBox(fit: BoxFit.scaleDown, child: Text(brl(valor), style: NBText.valorCartao.copyWith(fontSize: 16, color: cor))),
            ]),
          ),
        );
    Widget divisoria() => Container(width: 1, height: 34, color: NBColors.linha);
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
      decoration: BoxDecoration(color: NBColors.cartao, borderRadius: BorderRadius.circular(NBRadius.cartao), border: Border.all(color: NBColors.linha)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('RESUMO DO MÊS', style: NBText.eyebrow),
        const SizedBox(height: 6),
        Row(children: [
          coluna('Ganho', r.ganho, NBColors.verde),
          divisoria(),
          coluna('Gasto', r.gasto, NBColors.tinta),
          divisoria(),
          coluna('Sobrando', r.sobrando, r.sobrando < 0 ? NBColors.estouro : NBColors.verde),
        ]),
        const SizedBox(height: 8),
        Text('Ganho menos gasto, já com as compras no crédito.', style: NBText.legenda, textAlign: TextAlign.center),
      ]),
    );
  }
}
