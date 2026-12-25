/// De onde sai o orçado de uma categoria criada no meio do mês. Categoria nova
/// divide o dinheiro que o mês já tem: o "pode gastar" só sobe com a sobra que
/// ainda não estava em nenhuma categoria.
library;

import 'plano_mes.dart';

/// Sobra do mês (id null) ou outra categoria com dinheiro disponível.
typedef FonteOrcamento = ({String? id, String nome, double disponivel});

/// Fontes com dinheiro para ceder: a sobra primeiro, depois as categorias.
List<FonteOrcamento> fontesDoMes(LimiteMes l, {String? exceto}) {
  final cats = [
    for (final e in l.envelopes)
      if (e['id'] != exceto && l.disponivelDe(e) > 0.004)
        (id: e['id'] as String?, nome: e['nome_envelope'] as String? ?? 'Categoria', disponivel: l.disponivelDe(e)),
  ]..sort((a, b) => b.disponivel.compareTo(a.disponivel));
  return [
    if (l.resultadoProjetado > 0.004) (id: null, nome: 'Sobra do mês', disponivel: l.resultadoProjetado),
    ...cats,
  ];
}

/// O que muda no mês ao incluir uma categoria de [valor] com a [fonte].
class EfeitoCategoriaNova {
  EfeitoCategoriaNova(this.limite, this.valor, this.fonte);
  final LimiteMes? limite;
  final double valor;
  final FonteOrcamento? fonte;

  double get coberto {
    final d = fonte?.disponivel ?? 0;
    return ((d < valor ? d : valor) * 100).floorToDouble() / 100;
  }

  double get semCobertura => ((valor - coberto) * 100).roundToDouble() / 100;

  double get podeGastarAntes => limite?.podeGastar ?? 0;
  double get podeGastarDepois => podeGastarAntes + (fonte != null && fonte!.id == null ? coberto : 0);

  /// Quanto as estimativas passam do que resta no mês.
  double get acimaDoQueResta {
    final resta = podeGastarDepois > 0 ? podeGastarDepois : 0.0;
    final v = (limite?.semCobertura ?? 0) + semCobertura - resta;
    return semCobertura > 0 && v > 0.004 ? v : 0;
  }
}
