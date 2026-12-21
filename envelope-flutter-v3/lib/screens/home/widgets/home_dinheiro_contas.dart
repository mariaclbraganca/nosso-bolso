import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/envelopes_provider.dart';
import '../../../ui/theme/nb_theme.dart';

/// Dinheiro que a família tem agora nas contas (tabela `saldo_geral`, mantida
/// pelo gatilho do banco). Não é o "Sobrando" do mês.
class HomeDinheiroContas extends ConsumerWidget {
  const HomeDinheiroContas({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saldo = ref.watch(saldoGeralProvider).valueOrNull;
    final negativo = (saldo ?? 0) < 0;
    return Container(
      padding: const EdgeInsets.all(NBSpacing.l),
      decoration: BoxDecoration(
        color: NBColors.cartao,
        borderRadius: BorderRadius.circular(NBRadius.cartao),
        border: Border.all(color: NBColors.linha),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.account_balance_outlined, color: NBColors.verdeProfundo, size: 20),
          const SizedBox(width: NBSpacing.s),
          Expanded(child: Text('DINHEIRO NAS CONTAS AGORA', style: NBText.eyebrow)),
        ]),
        const SizedBox(height: 6),
        Text(
          saldo == null ? '—' : brl(saldo),
          style: NBText.valorCartao.copyWith(color: negativo ? const Color(0xFF8B0000) : NBColors.tinta),
        ),
        const SizedBox(height: 4),
        Text(
          'Soma das contas da família, sem a reserva. Deve ser igual ao que '
          'o app do banco mostra: se não bater, falta lançar alguma coisa.',
          style: NBText.legenda,
        ),
      ]),
    );
  }
}
