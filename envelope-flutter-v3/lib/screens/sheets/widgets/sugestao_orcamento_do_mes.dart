import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/plano/sugestao_orcamento.dart';
import '../../../core/providers/mes_provider.dart';
import '../../../core/providers/transacoes_provider.dart';
import '../../home/widgets/home_cartao_saldo.dart' show nomeMes;
import 'sugestao_orcamento_card.dart';

/// Liga o cartão de sugestão aos dados do app: categorias do orçamento,
/// lançamentos da família e o mês que está sendo planejado.
class SugestaoOrcamentoDoMes extends ConsumerWidget {
  const SugestaoOrcamentoDoMes({
    super.key,
    required this.categorias,
    required this.disponivel,
    required this.atual,
    required this.onAplicar,
  });
  final List<Map<String, dynamic>> categorias;
  final double disponivel;
  final double Function(String id) atual;
  final void Function(String id, double valor) onAplicar;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mes = ref.watch(mesAtualProvider);
    final resumos = resumirCategorias(
      envelopes: categorias,
      transacoes: ref.watch(transacoesStreamProvider).valueOrNull ?? const [],
      mes: mes,
    ).where((r) => r.orcado > 0 || r.media > 0).toList(); // ignora as que nunca foram usadas
    if (resumos.isEmpty) return const SizedBox.shrink();
    return SugestaoOrcamentoCard(
      key: ValueKey(mes),
      resumos: resumos,
      nomeMes: nomeMes(mes),
      disponivel: disponivel,
      atual: atual,
      onAplicar: onAplicar,
    );
  }
}
