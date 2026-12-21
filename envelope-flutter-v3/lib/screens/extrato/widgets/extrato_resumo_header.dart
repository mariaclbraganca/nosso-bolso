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
    final saldo = r.sobrando;
    final negativo = saldo < 0;

    return Container(
      padding: const EdgeInsets.all(NBSpacing.l),
      decoration: BoxDecoration(
        color: NBColors.cartao,
        borderRadius: BorderRadius.circular(NBRadius.cartao),
        border: Border.all(color: NBColors.linha),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('RESUMO DO MÊS', style: NBText.eyebrow),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: negativo ? NBColors.estouroClaro : NBColors.verdeClaro,
                  borderRadius: BorderRadius.circular(NBRadius.chip),
                ),
                child: Text(
                  negativo ? 'Déficit' : 'No azul',
                  style: NBText.legenda.copyWith(
                    fontWeight: FontWeight.w700,
                    color: negativo ? NBColors.estouro : NBColors.verdeProfundo,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _ColunaInfo(
                  titulo: 'Ganho',
                  valor: r.ganho,
                  corValor: NBColors.verde,
                  icone: Icons.arrow_downward_rounded,
                  corIcone: NBColors.verde,
                ),
              ),
              Container(width: 1, height: 36, color: NBColors.linha),
              Expanded(
                child: _ColunaInfo(
                  titulo: 'Gasto',
                  valor: r.gasto,
                  corValor: NBColors.tinta,
                  icone: Icons.arrow_upward_rounded,
                  corIcone: NBColors.tintaSuave,
                ),
              ),
              Container(width: 1, height: 36, color: NBColors.linha),
              Expanded(
                child: _ColunaInfo(
                  titulo: 'Sobrando',
                  valor: saldo,
                  corValor: negativo ? NBColors.estouro : NBColors.verde,
                  icone: negativo ? Icons.warning_amber_rounded : Icons.account_balance_wallet_outlined,
                  corIcone: negativo ? NBColors.estouro : NBColors.verde,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Sobrando é o resultado do mês: tudo o que a família ganhou menos tudo o que gastou '
            '(compras em qualquer forma + contas pagas). Não é o dinheiro nas contas: as compras '
            'no crédito só saem quando a fatura for paga, e a fatura paga neste mês já contou no '
            'mês das compras. O dinheiro que vocês têm agora está no Início, em "Dinheiro nas contas agora".',
            style: NBText.legenda,
          ),
        ],
      ),
    );
  }
}

class _ColunaInfo extends StatelessWidget {
  final String titulo;
  final double valor;
  final Color corValor;
  final IconData icone;
  final Color corIcone;

  const _ColunaInfo({
    required this.titulo,
    required this.valor,
    required this.corValor,
    required this.icone,
    required this.corIcone,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icone, size: 13, color: corIcone),
            const SizedBox(width: 4),
            Text(titulo, style: NBText.legenda),
          ],
        ),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            brl(valor, curto: true),
            style: NBText.valorCartao.copyWith(
              color: corValor,
              fontSize: 16,
            ),
          ),
        ),
      ],
    );
  }
}
