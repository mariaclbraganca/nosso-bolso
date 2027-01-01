import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'plano_provider.dart';

/// A categoria do VA não segue o orçado fixo: vale o crédito do mês mais a
/// sobra (ou menos o que passou) dos meses anteriores (`limiteVa`), menos as compras no VA (`gastoVa`).
/// As outras categorias voltam como vieram.
({Map<String, dynamic> env, double gasto}) categoriaComVa(
    WidgetRef ref, Map<String, dynamic> env, double gasto) {
  if (!ehEnvelopeVa(env)) return (env: env, gasto: gasto);
  final l = ref.watch(limiteMesProvider).valueOrNull;
  if (l == null || l.vaMensal <= 0) return (env: env, gasto: gasto);
  return (env: {...env, 'valor_planejado': l.limiteVa}, gasto: l.gastoVa);
}
