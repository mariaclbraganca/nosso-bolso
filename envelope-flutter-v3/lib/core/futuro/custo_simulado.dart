/// Um custo de uma simulação e o jeito de contar e de pagar.
library;

/// Como o valor de um custo é contado.
enum PorCusto {
  total('Valor total', 'Valor'),
  pessoa('Por pessoa', 'Valor por pessoa'),
  dia('Por dia', 'Valor por dia'),
  noite('Por noite', 'Valor por noite'),
  pessoaDia('Por pessoa, por dia', 'Valor por pessoa, por dia'),
  mes('Todo mês', 'Valor por mês'),
  ano('Uma vez por ano', 'Valor por ano'),
  km('Pela distância (combustível)', 'Preço do litro'),
  maior('% do maior custo', 'Porcentagem (%)'),
  folga('% de todos os outros', 'Porcentagem (%)');

  const PorCusto(this.rotulo, this.rotuloValor);
  final String rotulo;
  final String rotuloValor;

  bool get todoMes => this == mes || this == ano;
  bool get percentual => this == maior || this == folga;
}

enum Pagamento {
  vista('À vista'),
  parcelado('Parcelado, parcela igual'),
  financiado('Financiado, parcela que vai caindo');

  const Pagamento(this.rotulo);
  final String rotulo;
}

double lerNumero(Object? v) => (v as num?)?.toDouble() ?? 0;
int lerInteiro(Object? v, [int padrao = 0]) => (v as num?)?.toInt() ?? padrao;
T _enum<T extends Enum>(List<T> valores, Object? nome) =>
    valores.firstWhere((e) => e.name == nome, orElse: () => valores.first);

var _seq = 0;
String novoId() => '${DateTime.now().microsecondsSinceEpoch}-${_seq++}';

class CustoSimulado {
  const CustoSimulado({
    required this.id,
    required this.emoji,
    required this.nome,
    this.por = PorCusto.total,
    this.valor = 0,
    this.mesesAntes = 0,
    this.pagamento = Pagamento.vista,
    this.parcelas = 12,
    this.jurosMes = 0,
    this.entrada = 0,
    this.duracao = 0,
    this.km = 0,
    this.kmPorLitro = 0,
  });

  final String id;
  final String emoji;
  final String nome;
  final PorCusto por;

  /// O que a pessoa digitou (0 = ainda não sabe).
  final double valor;

  /// Quantos meses antes da data é pago.
  final int mesesAntes;
  final Pagamento pagamento;
  final int parcelas;
  final double jurosMes;
  final double entrada;

  /// Custo mensal: por quantos meses (0 = sem fim).
  final int duracao;
  final int km;
  final double kmPorLitro;

  CustoSimulado copyWith({double? valor, double? jurosMes}) => CustoSimulado.deMapa(
      {...paraMapa(), if (valor != null) 'valor': valor, if (jurosMes != null) 'juros': jurosMes});

  Map<String, dynamic> paraMapa() => {
        'id': id, 'emoji': emoji, 'nome': nome, 'por': por.name, 'valor': valor, 'antes': mesesAntes,
        'pag': pagamento.name, 'n': parcelas, 'juros': jurosMes, 'entrada': entrada, 'dur': duracao,
        'km': km, 'kml': kmPorLitro,
      };

  factory CustoSimulado.deMapa(Map<String, dynamic> m) => CustoSimulado(
        id: m['id'] as String? ?? novoId(),
        emoji: m['emoji'] as String? ?? '🏷️',
        nome: m['nome'] as String? ?? 'Custo',
        por: _enum(PorCusto.values, m['por']),
        valor: lerNumero(m['valor']),
        mesesAntes: lerInteiro(m['antes']),
        pagamento: _enum(Pagamento.values, m['pag']),
        parcelas: lerInteiro(m['n'], 12),
        jurosMes: lerNumero(m['juros']),
        entrada: lerNumero(m['entrada']),
        duracao: lerInteiro(m['dur']),
        km: lerInteiro(m['km']),
        kmPorLitro: lerNumero(m['kml']),
      );
}
