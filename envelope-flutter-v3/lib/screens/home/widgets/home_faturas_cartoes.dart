import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/plano/cartoes.dart';
import '../../../core/providers/cartoes_provider.dart';
import '../../../ui/theme/nb_theme.dart';
import '../../cartoes/cartoes_screen.dart';

/// "Faturas dos cartões" no Início: a fatura aberta de cada cartão.
/// Tocar abre a tela Cartões (no cartão tocado, ou em todos).
class HomeFaturasCartoes extends ConsumerWidget {
  const HomeFaturasCartoes({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cartoes = ref.watch(cartoesProvider).valueOrNull ?? const [Cartao.padrao];
    final hoje = DateTime.now();
    void abrir([String? id]) =>
        Navigator.of(context).push(MaterialPageRoute(builder: (_) => CartoesScreen(cartaoId: id)));

    return Material(
      color: NBColors.reservaClaro,
      borderRadius: BorderRadius.circular(NBRadius.cartao),
      child: InkWell(
        borderRadius: BorderRadius.circular(NBRadius.cartao),
        onTap: abrir,
        child: Padding(
          padding: const EdgeInsets.all(NBSpacing.l),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Icon(Icons.credit_card_rounded, color: NBColors.reserva, size: 20),
              const SizedBox(width: NBSpacing.s),
              Expanded(child: Text('FATURAS DOS CARTÕES', style: NBText.eyebrow.copyWith(color: NBColors.reserva))),
              Text('Ver compras ›', style: NBText.rotulo.copyWith(color: NBColors.reserva, fontSize: 13)),
            ]),
            const SizedBox(height: NBSpacing.s),
            Row(children: [
              for (final c in cartoes)
                Expanded(
                  child: GestureDetector(
                    onTap: () => abrir(c.id),
                    behavior: HitTestBehavior.opaque,
                    child: _Fatura(cartao: c, mes: mesDaFaturaAberta(c, hoje)),
                  ),
                ),
            ]),
          ]),
        ),
      ),
    );
  }
}

class _Fatura extends ConsumerWidget {
  const _Fatura({required this.cartao, required this.mes});
  final Cartao cartao;
  final String mes;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final total = ref.watch(faturaDoCartaoProvider((cartaoId: cartao.id, mesVenc: mes)));
    final venc = cartao.vencimento(mes);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('${cartao.nome} · vence ${venc.substring(8)}/${venc.substring(5, 7)}',
          maxLines: 1, overflow: TextOverflow.ellipsis, style: NBText.legenda.copyWith(color: NBColors.reserva)),
      FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Text(brl(total), style: NBText.valorCartao.copyWith(fontSize: 18, color: NBColors.tinta)),
      ),
    ]);
  }
}
