import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/contas_bancarias_provider.dart';
import '../../../core/providers/envelopes_provider.dart';
import '../../../ui/theme/nb_theme.dart';

/// Saldo total e de cada conta, para comparar com o app do banco. Tocar numa
/// conta mostra só os lançamentos daquela pessoa; tocar de novo mostra todos.
class SaldoContas extends ConsumerWidget {
  const SaldoContas({super.key, required this.usuarioId, required this.onEscolher});
  final String? usuarioId;
  final ValueChanged<String?> onEscolher;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final total = ref.watch(saldoGeralProvider).valueOrNull;
    final contas = ref.watch(contasBancariasProvider).valueOrNull ?? const <Map<String, dynamic>>[];
    if (total == null) return const SizedBox.shrink();
    double saldo(Map<String, dynamic> c) => (c['saldo_conta'] as num? ?? 0).toDouble();
    // Lançamento de quem não tem conta cadastrada: aparece, em vez de a soma não bater.
    final outros = contas.isEmpty ? 0.0 : total - contas.fold(0.0, (s, c) => s + saldo(c));
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      decoration: BoxDecoration(color: NBColors.cartao, borderRadius: BorderRadius.circular(NBRadius.cartao), border: Border.all(color: NBColors.linha)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Wrap(alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center, children: [
          Text('SALDO TOTAL HOJE', style: NBText.eyebrow),
          Text(brl(total), style: NBText.valorCartao.copyWith(fontSize: 24, color: total < 0 ? const Color(0xFF8B0000) : NBColors.tinta)),
        ]),
        const SizedBox(height: 4),
        for (final c in contas)
          _Linha('Conta ${'${c['nome'] ?? ''}'.split(' ').first}', saldo(c),
              marcada: usuarioId != null && usuarioId == c['id'],
              onTap: () => onEscolher(usuarioId == c['id'] ? null : c['id'] as String)),
        if (outros.abs() >= 0.005) _Linha('Sem conta definida', outros),
      ]),
    );
  }
}

class _Linha extends StatelessWidget {
  const _Linha(this.nome, this.valor, {this.marcada = false, this.onTap});
  final String nome;
  final double valor;
  final bool marcada;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: onTap != null,
        selected: marcada,
        child: InkWell(
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 44),
            decoration: const BoxDecoration(border: Border(top: BorderSide(color: NBColors.linha))),
            child: Row(children: [
              Expanded(child: Text(nome, style: marcada ? NBText.corpo.copyWith(fontWeight: FontWeight.w700, color: NBColors.verdeProfundo) : NBText.corpo)),
              const SizedBox(width: 8),
              Text(brl(valor), style: NBText.corpo.copyWith(fontWeight: FontWeight.w700, color: valor < 0 ? const Color(0xFF8B0000) : NBColors.tinta)),
              SizedBox(width: 22, child: onTap == null ? null : Icon(marcada ? Icons.check_rounded : Icons.chevron_right_rounded, size: 20, color: marcada ? NBColors.verdeProfundo : NBColors.tintaSuave)),
            ]),
          ),
        ),
      );
}
