import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../plano/contas_proximas.dart' show mesDoDia;
import '../plano/fatura_cartao.dart' show somarMeses;
import '../services/economia_api.dart';
import '../viver/economia.dart';
import '../viver/meta_gasto.dart';
import 'envelopes_provider.dart';
import 'orcamento_mes_provider.dart';
import 'plano_provider.dart';
import 'transacoes_provider.dart';
import 'usuarios_provider.dart';

export '../viver/economia.dart';
export '../viver/meta_gasto.dart';

final precosProvider = FutureProvider.autoDispose<Precos>((ref) => ref.watch(economiaApiProvider).precos());

final metaGastoProvider = FutureProvider.autoDispose.family<MetaGasto?, String>((ref, mes) async {
  if (ref.watch(perfilUsuarioLogadoProvider).valueOrNull?['familia_id'] == null) return null;
  return ref.watch(economiaApiProvider).meta(mes);
});

/// Um gasto do mês que dá para diminuir, com o limite e o que já saiu.
typedef GastoDoMes = ({String id, String nome, String emoji, double limite, double gasto, Map<String, dynamic> env});

/// Categorias de gasto de um mês, seja qual for o mês aberto na tela. Fora
/// ficam o que se guarda e o vale, que não vira dinheiro separado.
final gastosDoMesProvider = Provider.autoDispose.family<List<GastoDoMes>, String>((ref, mes) {
  final admin = ref.watch(perfilUsuarioLogadoProvider).valueOrNull?['role'] == 'admin', gastos = <String, double>{};
  for (final t in ref.watch(transacoesStreamProvider).valueOrNull ?? const <Map<String, dynamic>>[]) {
    final id = t['envelope_id'];
    if (t['deleted_at'] != null || t['tipo'] != 'despesa' || id is! String || !'${t['data']}'.startsWith(mes)) continue;
    gastos[id] = (gastos[id] ?? 0) + ((t['valor'] as num?)?.toDouble() ?? 0);
  }
  return [
    for (final e in _envelopes(ref, mes))
      if (!ehReserva(e) && !ehEnvelopeVa(e) && (admin || e['visivel_apenas_admin'] != true))
        (
          id: '${e['id']}', nome: '${e['nome_envelope'] ?? 'Categoria'}', emoji: '${e['emoji'] ?? ''}',
          limite: (e['valor_planejado'] as num?)?.toDouble() ?? 0, gasto: gastos[e['id']] ?? 0, env: e,
        ),
  ];
});

List<Map<String, dynamic>> _envelopes(Ref ref, String mes) => aplicarOrcadoDoMes(
      [for (final e in ref.watch(envelopesProvider).valueOrNull ?? const <Map<String, dynamic>>[]) if (e['deleted_at'] == null && valeNoMes(e, mes)) e],
      ref.watch(orcamentoMesProvider(mes)).valueOrNull ?? const {},
    );

/// Reservas e categorias de lazer do mês: podem receber o que sobrar.
final guardarEmProvider = Provider.autoDispose.family<List<({String id, String nome, double valor, bool reserva})>, String>((ref, mes) => [
      for (final e in _envelopes(ref, mes))
        if (ehReserva(e) || RegExp('lazer|passeio|divers').hasMatch('${e['nome_envelope']}'.toLowerCase()))
          (id: '${e['id']}', nome: '${e['nome_envelope']}', valor: (e['valor_planejado'] as num?)?.toDouble() ?? 0, reserva: ehReserva(e)),
    ]);

ContaDaMeta contaDaMeta(GastoDoMes g, String mes, DateTime agora) {
  final ano = int.parse(mes.substring(0, 4)), m = int.parse(mes.substring(5, 7)), dias = DateTime(ano, m + 1, 0).day;
  return ContaDaMeta(limite: g.limite, gasto: g.gasto, dia: mesDoDia(agora) == mes ? agora.day : dias, diasNoMes: dias);
}

String get mesDeHoje => mesDoDia(DateTime.now());
String get mesPassado => somarMeses(mesDeHoje, -1);

extension AcoesMetaGasto on WidgetRef {
  Future<void> guardarMetaDeGasto(MetaGasto m) async {
    await read(economiaApiProvider).guardarMeta(m);
    invalidate(metaGastoProvider(m.mes));
  }

  Future<void> apagarMetaDeGasto(String mes) async {
    await read(economiaApiProvider).apagarMeta(mes);
    invalidate(metaGastoProvider(mes));
  }
}
