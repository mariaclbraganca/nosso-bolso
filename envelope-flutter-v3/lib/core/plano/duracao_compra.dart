/// O que acaba e a gente repõe (fora da despensa): aprende pela quantidade e
/// pelos dias entre as compras, nunca só pelo valor.
library;

typedef Reposicao = ({DateTime data, double quantidade, double valor});

class DuracaoCompra {
  DuracaoCompra(List<Reposicao> compras, {this.diasDitos})
      : compras = [for (final c in compras) if (c.quantidade > 0) c]..sort((a, b) => a.data.compareTo(b.data));
  final List<Reposicao> compras;

  /// Quantos dias a pessoa disse que a última compra dura. Vale até a seguinte.
  final int? diasDitos;

  /// Uso por dia: o que a pessoa disse da última compra ou, sem isso, as compras
  /// que já acabaram. Null: ainda não dá para saber.
  double? get porDia {
    if (compras.isNotEmpty && (diasDitos ?? 0) > 0) return compras.last.quantidade / diasDitos!;
    if (compras.length >= 2) {
      final dias = compras.last.data.difference(compras.first.data).inDays;
      if (dias > 0) return compras.take(compras.length - 1).fold(0.0, (s, c) => s + c.quantidade) / dias;
    }
    return null;
  }

  bool get aprendeu => compras.length >= 2 && compras.last.data.isAfter(compras.first.data);
  int? get dura => porDia == null ? null : (compras.last.quantidade / porDia!).round();
  DateTime? get proxima => dura == null ? null : compras.last.data.add(Duration(days: dura!));

  double precoDe(Reposicao c) => c.valor / c.quantidade;

  /// Quanto custa por mês no preço da última compra.
  double? get porMes => porDia == null ? null : porDia! * 30 * precoDe(compras.last);

  /// Mudança do preço da medida contra a compra anterior: .1 é 10% mais caro.
  double? get mudouPreco => compras.length < 2 ? null : precoDe(compras.last) / precoDe(compras[compras.length - 2]) - 1;
}
