import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../constants.dart';
import '../plano/cartoes.dart';
import '../plano/fatura_cartao.dart';
import '../plano/pendentes_fatura.dart';
import 'compras_provider.dart';
import 'envelopes_provider.dart';
import 'plano_provider.dart';
import 'transacoes_provider.dart';
import 'usuarios_provider.dart';

/// Cartões da família (tabela `cartoes`). Sem a tabela, só o Nubank.
final cartoesProvider = FutureProvider<List<Cartao>>((ref) async {
  final fam = ref.watch(perfilUsuarioLogadoProvider).valueOrNull?['familia_id'] as String?;
  if (fam == null) return const [Cartao.padrao];
  try {
    final r = await supabase.from('cartoes').select().eq('familia_id', fam).isFilter('deleted_at', null).order('principal', ascending: false);
    final lista = [for (final m in r) Cartao.deMapa(m)];
    return lista.isEmpty ? const [Cartao.padrao] : lista;
  } catch (_) {
    return const [Cartao.padrao];
  }
});

List<Cartao> cartoesOuPadrao(Ref ref) => ref.watch(cartoesProvider).valueOrNull ?? const [Cartao.padrao];

/// Todas as compras no crédito, de todos os cartões e meses: despesas
/// confirmadas e capturas do Nubank ainda sem envelope.
final comprasCartaoProvider = Provider<List<CompraCartao>>((ref) {
  final cartoes = cartoesOuPadrao(ref);
  final envs = ref.watch(envelopesProvider).valueOrNull ?? const <Map<String, dynamic>>[];
  final idsVa = {for (final e in envs) if (ehEnvelopeVa(e)) e['id'] as String};
  // envelope antigo "Cartão <nome>" → cartão de mesmo nome (compras antes do campo cartao_id)
  final envParaCartao = <String, String>{
    for (final e in envs)
      if (ehEnvelopeOutroCartao(e))
        for (final c in cartoes)
          if (!c.principal && _norm(c.nome) == _norm(e['nome_envelope'])) e['id'] as String: c.id,
  };
  final idsOutro = {for (final e in envs) if (ehEnvelopeOutroCartao(e)) e['id'] as String};
  final principal = cartoes.where((c) => c.principal).firstOrNull ?? cartoes.first;
  final transacoes = ref.watch(transacoesStreamProvider).valueOrNull ?? const <Map<String, dynamic>>[];
  final pendentes = ref.watch(comprasPendentesProvider).valueOrNull ?? const <Map<String, dynamic>>[];
  final lista = <CompraCartao>[];
  for (final t in transacoes) {
    if (t['deleted_at'] != null || t['tipo'] != 'despesa' || idsVa.contains(t['envelope_id'])) continue;
    // envelope de outro cartão sem cartão cadastrado: não cai em nenhuma fatura conhecida
    if (t['cartao_id'] == null && idsOutro.contains(t['envelope_id']) && !envParaCartao.containsKey(t['envelope_id'])) continue;
    final cartao = cartaoDaDespesa(t, cartoes, envParaCartao);
    if (cartao == null) continue;
    lista.add((
      id: t['id'] as String?,
      cartaoId: cartao,
      data: (t['data'] ?? '').toString().substring(0, 10),
      valor: (t['valor'] as num).toDouble(),
      descricao: (t['descricao'] as String?) ?? '',
      usuarioId: t['usuario_id'] as String?,
      envelopeId: t['envelope_id'] as String?,
      pendente: false,
    ));
  }
  for (final p in pendentesSemLancamento(pendentes, transacoes)) {
    final data = (p['data_compra'] ?? '').toString();
    if (formaDaCaptura(p) != 'credito' || data.length < 10) continue;
    lista.add((
      id: null,
      cartaoId: principal.id,
      data: data.substring(0, 10),
      valor: ((p['valor_total'] ?? p['valor']) as num).toDouble(),
      descricao: (p['supermercado'] ?? p['estabelecimento'] ?? p['descricao'] ?? 'Compra capturada').toString(),
      usuarioId: p['usuario_id'] as String?,
      envelopeId: null,
      pendente: true,
    ));
  }
  lista.sort((a, b) => b.data.compareTo(a.data));
  return lista;
});

/// Total da fatura de cada cartão que vence em 'YYYY-MM'.
final faturaDoCartaoProvider = Provider.family<double, ({String cartaoId, String mesVenc})>((ref, a) {
  final cartao = cartoesOuPadrao(ref).firstWhere((c) => c.id == a.cartaoId, orElse: () => Cartao.padrao);
  final compromissos = ref.watch(compromissosCartaoProvider).valueOrNull ?? const <Map<String, dynamic>>[];
  return totalDaFatura(cartao, a.mesVenc, ref.watch(comprasCartaoProvider), comprometidoNaFatura(compromissos, a.mesVenc));
});

String _norm(Object? s) => (s as String? ?? '').toLowerCase().replaceAll(RegExp('[ãâá]'), 'a').trim();

/// Cartão de cada despesa no crédito (id da transação → id do cartão).
final cartaoPorTransacaoProvider = Provider<Map<String, String>>((ref) => {
      for (final c in ref.watch(comprasCartaoProvider))
        if (c.id != null) c.id!: c.cartaoId,
    });

/// Forma de uma transação para o filtro do Extrato: id do cartão, 'va', 'dinheiro' ou 'pix'.
String formaNoExtrato(Map<String, dynamic> t, Map<String, String> porCartao, Set<Object?> idsVa) {
  final c = porCartao[t['id']];
  if (c != null) return c;
  if (t['forma_pagamento'] == 'dinheiro') return 'dinheiro';
  return t['forma_pagamento'] == 'va' || idsVa.contains(t['envelope_id']) ? 'va' : 'pix';
}
