/// Resultado de uma simulação: o veredito, as somas e o que falta.
library;

enum NivelVeredito { ok, quase, nao }

enum Veredito {
  faltaOrcar('Falta orçar', NivelVeredito.quase),
  cabe('Cabe', NivelVeredito.ok),
  melhora('Melhora o mês', NivelVeredito.ok),
  comAjustes('Cabe com ajustes', NivelVeredito.quase),
  naoCabe('Ainda não cabe', NivelVeredito.nao);

  const Veredito(this.rotulo, this.nivel);
  final String rotulo;
  final NivelVeredito nivel;
}

/// Somas da simulação. [naHora]: pago de uma vez (à vista e entradas).
/// [mes]: quanto o mês da data muda (negativo = alivia).
typedef ContaSimulacao = ({
  double total, double naHora, double parcela, double juros, double mensalNovo, double contasQueSaem, double mes,
});

class Diagnostico {
  const Diagnostico({
    required this.falta, required this.mesDaFalta, required this.pior,
    required this.sobra, required this.extra, required this.doObjetivo,
  });

  /// Quanto falta para pagar o que vence até [mesDaFalta].
  final double falta;
  final int? mesDaFalta;

  /// Parte da falta que é deste objetivo; o resto são os meses no vermelho.
  final double doObjetivo;

  /// O mês mais apertado depois do peso mensal (null = sem peso mensal).
  final double? pior;
  final double sobra;

  /// Quanto a mais por mês faria caber.
  final double extra;

  bool get okNaHora => falta < 0.01;
  bool get okPorMes => pior == null || pior! >= -0.01;
  bool get ok => okNaHora && okPorMes;
}
