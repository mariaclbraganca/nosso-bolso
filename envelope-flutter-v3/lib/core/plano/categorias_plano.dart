/// Monta as categorias do plano do mês a partir do que a pessoa definiu, da
/// base do rascunho e do que já foi gasto.
library;

import 'plano_mensal.dart';
import 'sugestao_orcamento.dart';

/// [definidos] = valores gravados para o mês (a pessoa escolheu, ou o plano
/// salvo). No rascunho, o que não foi definido segue a [base].
List<CategoriaPlano> categoriasDoPlano({
  required List<Map<String, dynamic>> envelopes,
  required Map<String, double> definidos,
  required Map<String, double> anteriores,
  required Map<String, double> gastos,
  required List<ResumoCategoria> resumos,
  required List<SugestaoCategoria> sugestoes,
  required bool rascunho,
  required BaseRascunho base,
}) {
  final porId = {for (final r in resumos) r.id: r};
  final sug = {for (final s in sugestoes) s.id: s};
  return [
    for (final e in envelopes)
      () {
        final id = e['id'] as String;
        final media = porId[id]?.media ?? 0;
        final temporaria = e['temporaria_mes'] != null;
        final daBase = switch (base) {
          BaseRascunho.astrix => sug[id]?.valor ?? 0,
          BaseRascunho.media => arredondar10(media),
          BaseRascunho.anterior => anteriores[id] ?? 0,
          BaseRascunho.branco => 0.0,
        };
        final proprio = ((e['valor_planejado'] as num?) ?? 0).toDouble();
        // Temporária criada para este mês já nasce com o valor que a pessoa deu.
        final seguir = !rascunho || temporaria ? proprio : daBase;
        return CategoriaPlano(
          env: e,
          valor: definidos[id] ?? seguir,
          gasto: gastos[id] ?? 0,
          media: media,
          definido: definidos.containsKey(id) || temporaria,
          sugestao: rascunho && !temporaria ? daBase : null,
          motivo: rascunho && base == BaseRascunho.astrix ? sug[id]?.motivo : null,
        );
      }(),
  ];
}
