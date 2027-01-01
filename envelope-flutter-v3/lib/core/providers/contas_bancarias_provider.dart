import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../constants.dart';
import 'envelopes_provider.dart';
import 'transacoes_provider.dart';
import 'usuarios_provider.dart';

/// Saldo da conta de cada pessoa da família (`usuarios.saldo_conta`). O banco
/// mantém o valor (gatilho `trg_saldo_da_conta`, mesma regra do saldo total);
/// aqui só se lê, de novo a cada lançamento ou mudança do saldo total.
final contasBancariasProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final fam = ref.watch(perfilUsuarioLogadoProvider).asData?.value?['familia_id'];
  ref.watch(saldoGeralProvider);
  ref.watch(transacoesStreamProvider);
  if (fam == null) return const [];
  return supabase
      .from('usuarios')
      .select('id, nome, saldo_conta')
      .eq('familia_id', fam)
      .not('saldo_conta', 'is', null)
      .order('created_at', ascending: true);
});
