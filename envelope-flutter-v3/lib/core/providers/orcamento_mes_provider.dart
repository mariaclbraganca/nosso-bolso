import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/api_service.dart';
import 'usuarios_provider.dart';

/// Orçado gravado para o mês (envelope_id → valor). Envelope sem valor aqui usa
/// o valor planejado do próprio envelope. Se o servidor ainda não tem o orçado
/// por mês, volta vazio e tudo segue como antes.
final orcamentoMesProvider = FutureProvider.autoDispose.family<Map<String, double>, String>((ref, mes) async {
  try {
    return orcadoGravado(await ref.watch(itensOrcamentoProvider(mes).future));
  } catch (_) {
    return {};
  }
});

/// Resposta do servidor para o orçado do mês (a falha aparece para quem lê).
final itensOrcamentoProvider = FutureProvider.autoDispose.family<List<Map<String, dynamic>>, String>((ref, mes) async {
  final fam = ref.watch(perfilUsuarioLogadoProvider).valueOrNull?['familia_id'] as String? ?? '';
  if (fam.isEmpty) return const [];
  return (await ApiService.get('/orcamento/$mes', fam)).cast<Map<String, dynamic>>();
});

Map<String, double> orcadoGravado(List<Map<String, dynamic>> itens) => {
      for (final i in itens)
        if (i['fonte'] == 'mes') i['envelope_id'] as String: (i['valor_planejado'] as num).toDouble(),
    };

/// Estimativa das categorias cujo orçado do mês não cobre tudo.
final estimativasMesProvider = FutureProvider.autoDispose.family<Map<String, double>, String>((ref, mes) async {
  try {
    return {
      for (final i in await ref.watch(itensOrcamentoProvider(mes).future))
        if (i['estimativa'] != null) i['envelope_id'] as String: (i['estimativa'] as num).toDouble(),
    };
  } catch (_) {
    return {};
  }
});

/// Envelopes com o valor planejado do mês aplicado e, se houver, a estimativa.
List<Map<String, dynamic>> aplicarOrcadoDoMes(
  List<Map<String, dynamic>> envelopes,
  Map<String, double> orcado, [
  Map<String, double> estimativas = const {},
]) =>
    [
      for (final e in envelopes)
        if (orcado.containsKey(e['id']) || estimativas.containsKey(e['id']))
          {
            ...e,
            if (orcado.containsKey(e['id'])) 'valor_planejado': orcado[e['id']],
            if (estimativas.containsKey(e['id'])) 'estimativa_mes': estimativas[e['id']],
          }
        else
          e,
    ];

/// Categoria temporária (`temporaria_mes`) só aparece no mês dela; as fixas,
/// em todos. No histórico (Extrato, relatórios) ela continua com o nome.
bool valeNoMes(Map<String, dynamic> e, String mes) {
  final t = e['temporaria_mes'] as String?;
  return t == null || t == mes;
}
