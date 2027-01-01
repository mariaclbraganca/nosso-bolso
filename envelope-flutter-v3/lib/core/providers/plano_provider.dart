import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../plano/cartoes.dart';
import '../plano/pendentes_fatura.dart';
import 'cartoes_provider.dart';
import '../plano/plano_mes.dart';
import '../plano/sobra_vale.dart';
import '../services/api_service.dart';
import 'compras_provider.dart';
import 'contas_provider.dart';
import 'envelopes_provider.dart';
import 'fixos_provider.dart';
import 'mes_provider.dart';
import 'orcamento_mes_provider.dart';
import 'transacoes_provider.dart';
import 'usuarios_provider.dart';

String _familia(Ref ref) =>
    ref.watch(perfilUsuarioLogadoProvider).valueOrNull?['familia_id'] as String? ?? '';

/// Entradas previstas do mês (o backend replica as recorrentes do mês anterior).
final entradasMesProvider =
    FutureProvider.autoDispose.family<List<Map<String, dynamic>>, String>((ref, mes) async {
  final fam = _familia(ref);
  if (fam.isEmpty) return [];
  final lista = await ApiService.get('/plano/entradas', fam, params: {'mes': mes});
  return lista.cast<Map<String, dynamic>>();
});

double valeDasReceitas(List<Map<String, dynamic>> receitas) =>
    receitas.where((r) => r['tipo'] == 'vale').fold(0.0, (s, r) => s + ((r['valor'] as num?) ?? 0));

/// Crédito do vale num mês que já passou: fica guardado, para não buscar a cada abertura da tela.
final creditoValeProvider =
    FutureProvider.family<double, String>((ref, mes) async => valeDasReceitas(await ref.watch(entradasMesProvider(mes).future)));

/// Parcelas e assinaturas do cartão que caem nas próximas faturas.
final compromissosCartaoProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final fam = _familia(ref);
  if (fam.isEmpty) return [];
  final lista = await ApiService.get('/plano/cartao', fam);
  return lista.cast<Map<String, dynamic>>();
});

/// Envelope que guarda dinheiro (reserva ou objetivo): acumula, não é gasto do mês.
bool ehReserva(Map<String, dynamic> env) =>
    env['is_reserva'] == true || env['natureza'] == 'reserva' || env['natureza'] == 'objetivo';

/// Envelope do vale-alimentação (conta própria, fora do limite do salário).
bool ehEnvelopeVa(Map<String, dynamic> env) =>
    (env['nome_envelope'] as String? ?? '').toLowerCase().replaceAll('ã', 'a').contains('vale alimenta');

/// A captura é do mês [mes]? (sem data, vale no mês atual, como antes.)
bool _doMes(Map<String, dynamic> p, String mes) {
  final d = (p['data_compra'] ?? p['data'])?.toString() ?? '';
  return d.length < 7 || d.substring(0, 7) == mes;
}

/// Forma de pagamento de uma despesa. Lançamentos antigos sem forma vieram da
/// captura do cartão; no envelope de VA, a forma é sempre VA. Compra de outro
/// cartão (campo cartao_id de um cartão não principal, ou o envelope antigo
/// "Cartão Bia") é 'outro_cartao': não cai na fatura do Nubank.
String formaDaDespesa(Map<String, dynamic> t, Set<String> idsVa,
    {Set<String> idsOutroCartao = const {}, Set<String> cartoesOutros = const {}}) {
  if (idsVa.contains(t['envelope_id'])) return 'va';
  final cartao = t['cartao_id'] as String?;
  if (cartao != null) return cartoesOutros.contains(cartao) ? 'outro_cartao' : 'credito';
  if (idsOutroCartao.contains(t['envelope_id'])) return 'outro_cartao';
  return (t['forma_pagamento'] as String?) ?? 'credito';
}

/// Compras do mês para o limite: despesas confirmadas + capturas do Nubank
/// ainda sem envelope (já descontam do disponível). A captura vale no mês da
/// data da COMPRA: uma pendência de outubro não entra no mês nem na fatura de
/// novembro, mesmo que ainda esteja sem envelope. Captura que já tem despesa
/// lançada (mesmo valor, até 1 dia) não conta de novo.
List<CompraMes> comprasDoMes(
  List<Map<String, dynamic>> transacoes,
  List<Map<String, dynamic>> pendentes,
  Set<String> idsVa, {
  String? mes,
  Set<String> idsOutroCartao = const {},
  Set<String> cartoesOutros = const {},
}) =>
    [
      for (final t in transacoes)
        if (t['tipo'] == 'despesa')
          (
          valor: (t['valor'] as num).toDouble(),
          envelopeId: t['envelope_id'] as String?,
          forma: formaDaDespesa(t, idsVa, idsOutroCartao: idsOutroCartao, cartoesOutros: cartoesOutros),
        ),
      for (final p in pendentesSemLancamento(pendentes, transacoes))
        if (mes == null || _doMes(p, mes))
          (valor: ((p['valor_total'] ?? p['valor']) as num? ?? 0).toDouble(), envelopeId: null, forma: formaDaCaptura(p)),
    ];

/// O limite de compras do mês selecionado (mesma conta do protótipo aprovado).
final limiteMesProvider = Provider.autoDispose<AsyncValue<LimiteMes>>((ref) {
  final mes = ref.watch(mesAtualProvider);
  final receitas = ref.watch(entradasMesProvider(mes));
  final receitasAnteriores = ref.watch(entradasMesProvider(somarMeses(mes, -1))).valueOrNull ?? const [];
  final compromissos = ref.watch(compromissosCartaoProvider);
  if (receitas.hasError) return AsyncValue.error(receitas.error!, receitas.stackTrace!);
  if (compromissos.hasError) return AsyncValue.error(compromissos.error!, compromissos.stackTrace!);
  if (!receitas.hasValue || !compromissos.hasValue) return const AsyncValue.loading();

  final orcado = ref.watch(orcamentoMesProvider(mes)).valueOrNull ?? const <String, double>{};
  final estimativas = ref.watch(estimativasMesProvider(mes)).valueOrNull ?? const <String, double>{};
  final todosEnvelopes = aplicarOrcadoDoMes(ref.watch(envelopesProvider).valueOrNull ?? const <Map<String, dynamic>>[], orcado, estimativas)
      .where((e) => e['deleted_at'] == null && valeNoMes(e, mes))
      .toList();
  final idsVa = {for (final e in todosEnvelopes) if (ehEnvelopeVa(e)) e['id'] as String};
  final boletos = ref.watch(contasMesProvider(mes)).valueOrNull ?? const <Map<String, dynamic>>[];

  final cartoesOutros = {for (final c in ref.watch(cartoesProvider).valueOrNull ?? const <Cartao>[]) if (!c.principal) c.id};

  // O vale acumula: a sobra passa para o mês seguinte e o que estourou desconta dele.
  final todas = ref.watch(transacoesStreamProvider).valueOrNull ?? const <Map<String, dynamic>>[];
  final gastoVale = <String, double>{};
  for (final t in todas) {
    final d = t['data']?.toString() ?? '';
    if (d.length < 7 || t['deleted_at'] != null || t['tipo'] != 'despesa') continue;
    if (formaDaDespesa(t, idsVa, cartoesOutros: cartoesOutros) != 'va') continue;
    gastoVale.update(d.substring(0, 7), (v) => v + (t['valor'] as num), ifAbsent: () => (t['valor'] as num).toDouble());
  }
  final vaMensal = valeDasReceitas(receitas.value!);
  // Enquanto o mês antigo não chega, vale o crédito deste mês (costuma ser igual).
  final sobraVa = vaMensal <= 0 ? 0.0 : sobraDoVale(mes, gastoVale, (m) => ref.watch(creditoValeProvider(m)).valueOrNull ?? vaMensal);

  return AsyncValue.data(LimiteMes(
    mes: mes,
    receitas: receitas.value!,
    contasDoMes: [...ref.watch(fixosMesAtualProvider), ...boletos],
    compromissos: compromissos.value!,
    envelopes: todosEnvelopes.where((e) => !ehReserva(e) && !idsVa.contains(e['id'])).toList(),
    compras: comprasDoMes(
      ref.watch(transacoesComDetalhesProvider),
      ref.watch(comprasPendentesProvider).valueOrNull ?? const [],
      idsVa,
      mes: mes,
      idsOutroCartao: {for (final e in todosEnvelopes) if (ehEnvelopeOutroCartao(e)) e['id'] as String},
      cartoesOutros: cartoesOutros,
    ),
    vaSobraAnterior: sobraVa,
    dinheiroAnterior: salarioAnterior(receitasAnteriores),
  ));
});

/// Salário do mês anterior que paga as contas deste mês: o recebido (ou a
/// parte reservada para as contas) ou, se ainda não marcado, o previsto.
double salarioAnterior(List<Map<String, dynamic>> receitasAnteriores) => receitasAnteriores
    .where((r) => (r['tipo'] ?? 'dinheiro') == 'dinheiro')
    .fold(0.0, (s, r) => s + ((r['recebido'] == true ? r['valor_recebido'] : null) ?? r['valor'] as num? ?? 0).toDouble());

/// Paga parte de uma conta (gasto fixo); o backend registra no Extrato.
Future<void> pagarParteDaConta(String fixoId, double valor) =>
    ApiService.post('/fixos/$fixoId/pagamento', {'valor': valor});
