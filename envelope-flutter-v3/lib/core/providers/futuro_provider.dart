import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import '../futuro/futuro_base.dart';
import '../futuro/simulador.dart';
import '../futuro/sugestoes_custo.dart';
import '../plano/contas_lista.dart' show juntarContas;
import '../plano/falas.dart' show nomeDoMes;
import '../plano/fatura_cartao.dart';
import '../plano/plano_mensal.dart';
import '../services/financeiro_ext_service.dart';
import 'fixos_provider.dart';
import 'plano_mensal_provider.dart';
import 'plano_provider.dart';
import 'transacoes_provider.dart';
import 'usuarios_provider.dart';

/// Contas em aberto de qualquer mês, numa chamada só. Os meses mais à frente
/// são montados daqui: pedir cada mês ao servidor criaria as contas dele.
final contasAbertasProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final fam = ref.watch(perfilUsuarioLogadoProvider).valueOrNull?['familia_id'] as String? ?? '';
  return fam.isEmpty ? const [] : FinanceiroExtService.getContas(fam, incluirPagas: false);
});

final cenarioFuturoProvider = StateProvider<CenarioFuturo>((ref) => CenarioFuturo.orcado);

double _n(Object? v) => (v as num?)?.toDouble() ?? 0;

/// Os próximos meses, a partir do mês que vem: o primeiro é o próprio plano do
/// Planejar; os outros repetem o que é certo e somam as parcelas de cada um.
final futuroBaseProvider = Provider.autoDispose<AsyncValue<FuturoBase>>((ref) {
  final hoje = mesDeHoje(), mes = somarMeses(hoje, 1);
  final plano = ref.watch(planoMensalProvider(mes));
  if (!plano.hasValue) return plano.hasError ? AsyncValue.error(plano.error!, plano.stackTrace ?? StackTrace.empty) : const AsyncValue.loading();
  final p = plano.requireValue;
  final gravadoHoje = ref.watch(orcadoGravadoProvider(hoje)).valueOrNull ?? const <String, double>{};
  // Mês atual só entra na média quando já está no fim: meio mês puxaria para baixo.
  final mesDaMedia = DateTime.now().day >= 25 ? mes : hoje;
  final transacoes = ref.watch(transacoesStreamProvider).valueOrNull ?? const <Map<String, dynamic>>[];

  LinhaFuturo conta(Map<String, dynamic> c) => (nome: c['nome'] as String? ?? 'Conta', valor: _n(c['valor']), detalhe: null);
  LinhaFuturo renda(Map<String, dynamic> r, double v) => (nome: r['nome'] as String? ?? 'Renda', valor: v, detalhe: r['quem'] as String?);

  final todas = [...p.categorias, ...p.livres];
  final compras = comprasPorCategoria(transacoes, mesDaMedia);
  return AsyncValue.data(FuturoBase(
    mesInicial: mes,
    receitasDoPrimeiro: [for (final r in p.receitas) renda(r, valorDaReceita(r))],
    receitasFixas: [for (final r in p.receitas) if (r['recorrente'] == true && r['tipo'] != 'eventual') renda(r, _n(r['valor']))],
    contasFixas: [for (final c in p.contas) if (c['recorrente'] == true) conta(c)],
    contasPorMes: {
      ...contasDosOutrosMeses(ref.watch(fixosStreamProvider).valueOrNull ?? const [], ref.watch(contasAbertasProvider).valueOrNull ?? const [], mes),
      mes: [for (final c in p.contas) conta(c)],
    },
    compromissos: ref.watch(compromissosCartaoProvider).valueOrNull ?? const [],
    categorias: [
      for (final c in todas)
        if (!c.soNesteMes)
          (
            id: c.id,
            nome: c.nome,
            // Plano ainda não salvo: vale o orçado de hoje, não a sugestão.
            valor: p.rascunho && !c.definido ? gravadoHoje[c.id] ?? _n(c.env['valor_planejado']) : c.valor,
            compras3Meses: compras[c.id] ?? 0,
          ),
    ]..removeWhere((c) => c.valor < 0.005),
    soNoPrimeiro: p.semCobertura + todas.where((c) => c.soNesteMes).fold(0.0, (s, c) => s + c.valor),
    media3Meses: ref.watch(resumosPlanoProvider(mesDaMedia)).fold(0.0, (s, r) => s + r.media),
    incertas: [for (final r in p.incertas) if (r['tipo'] == 'eventual') renda(r, _n(r['valor']))],
    decimoTerceiro: decimoTerceiroRecebido(transacoes, hoje),
    origemDoOrcado: p.rascunho ? 'orçado de ${nomeDoMes(hoje)}' : 'plano de ${nomeDoMes(mes)}',
    periodoDaMedia: '${nomeDoMes(somarMeses(mesDaMedia, -3))} a ${nomeDoMes(somarMeses(mesDaMedia, -1))}',
  ));
});

/// Contas que já existem em meses depois de [primeiro] (sem as faturas).
Map<String, List<LinhaFuturo>> contasDosOutrosMeses(
    List<Map<String, dynamic>> fixos, List<Map<String, dynamic>> boletos, String primeiro) {
  final r = <String, List<LinhaFuturo>>{};
  for (final c in juntarContas([for (final f in fixos) if (f['deleted_at'] == null) f], boletos)) {
    final venc = c['origem'] == 'fixo' ? c['mes'] : c['vencimento'];
    final mes = venc is String && venc.length >= 7 ? venc.substring(0, 7) : '';
    if (mes.compareTo(primeiro) <= 0 || ehContaDeFatura(c)) continue;
    (r[mes] ??= []).add((nome: c['nome'] as String? ?? 'Conta', valor: _n(c['valor']), detalhe: null));
  }
  return r;
}

/// Quantas compras cada categoria teve nos 3 meses antes de [mes].
Map<String, int> comprasPorCategoria(List<Map<String, dynamic>> transacoes, String mes) {
  final de = somarMeses(mes, -3), r = <String, int>{};
  for (final t in transacoes) {
    final id = t['envelope_id'], data = '${t['data']}';
    if (id is! String || t['tipo'] != 'despesa' || t['deleted_at'] != null) continue;
    if (data.compareTo('$de-01') >= 0 && data.compareTo('$mes-01') < 0) r[id] = (r[id] ?? 0) + 1;
  }
  return r;
}

/// 13º que caiu no último dezembro (0 = não achou).
double decimoTerceiroRecebido(List<Map<String, dynamic>> transacoes, String mesAtual) {
  final ano = int.parse(mesAtual.substring(0, 4)), dezembro = mesAtual.endsWith('-12') ? mesAtual : '${ano - 1}-12';
  return transacoes
      .where((t) => t['tipo'] == 'receita' && t['deleted_at'] == null && '${t['data']}'.startsWith(dezembro))
      .where((t) => RegExp(r'\b(13\s?[ºo°]|13 salario|decimo terceiro)').hasMatch(semAcento(t['descricao'])))
      .fold(0.0, (s, t) => s + _n(t['valor']));
}

final simuladorProvider = Provider.autoDispose<AsyncValue<Simulador>>((ref) {
  final cenario = ref.watch(cenarioFuturoProvider);
  return ref.watch(futuroBaseProvider).whenData((b) => Simulador(b, cenario));
});

/// Juros médios de veículo e imóvel (Banco Central). Sem resposta, vale a
/// última média conhecida.
final taxasCreditoProvider = FutureProvider<TaxasCredito>((ref) async {
  Future<double> serie(int n, double padrao) async {
    try {
      final r = await http
          .get(Uri.parse('https://api.bcb.gov.br/dados/serie/bcdata.sgs.$n/dados/ultimos/1?formato=json'))
          .timeout(const Duration(seconds: 6));
      final v = double.tryParse('${((jsonDecode(r.body) as List).last as Map)['valor']}');
      return v != null && v > 0 && v < 10 ? v : padrao;
    } catch (_) {
      return padrao;
    }
  }

  final r = await Future.wait([serie(25471, taxasPadrao.veiculo), serie(25497, taxasPadrao.imovel)]);
  return (veiculo: r[0], imovel: r[1]);
});
