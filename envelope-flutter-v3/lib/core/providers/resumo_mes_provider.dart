import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../plano/cartoes.dart';
import '../plano/contas_lista.dart';
import '../plano/resumo_mes.dart';
import 'cartoes_provider.dart';
import 'contas_provider.dart';
import 'fixos_provider.dart';
import 'mes_provider.dart';
import 'transacoes_provider.dart';

/// Resumo do mês selecionado (Ganho, Gasto, Sobrando) — ver resumo_mes.dart.
final resumoMesProvider = Provider.autoDispose<ResumoMes>((ref) {
  final mes = ref.watch(mesAtualProvider);
  final boletos = ref.watch(contasMesProvider(mes)).valueOrNull ?? const <Map<String, dynamic>>[];
  final cartoes = ref.watch(cartoesProvider).valueOrNull ?? const <Cartao>[];
  return calcularResumoMes(
    transacoes: ref.watch(transacoesStreamProvider).valueOrNull ?? const [],
    mes: mes,
    contas: juntarContas(ref.watch(fixosMesAtualProvider), boletos),
    nomesCartoes: [for (final c in cartoes) c.nome],
  );
});
