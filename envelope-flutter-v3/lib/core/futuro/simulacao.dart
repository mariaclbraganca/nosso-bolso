/// Uma simulação "e se": qualquer objetivo, descrito por uma lista de custos.
/// O tipo só muda as sugestões que aparecem; a conta é a mesma para todos.
library;

import 'custo_simulado.dart';
export 'custo_simulado.dart';

class Simulacao {
  const Simulacao({
    required this.id,
    required this.tipo,
    required this.nome,
    required this.quando,
    this.jaTem = 0,
    this.pessoas = 1,
    this.dias = 1,
    this.custos = const [],
    this.mudancaRenda = 0,
    this.contasQueSaem = const [],
    this.acoes = const [],
    this.rendaExtra = 0,
    this.metaId,
  });

  final String id;

  /// Nome do atalho usado ('viagem', 'carro', 'outro'…): só escolhe sugestões.
  final String tipo;
  final String nome;

  /// 'yyyy-MM' em que acontece.
  final String quando;
  final double jaTem;
  final int pessoas;
  final int dias;
  final List<CustoSimulado> custos;
  final double mudancaRenda;

  /// Nomes das contas que deixam de existir.
  final List<String> contasQueSaem;

  /// Chaves das ações ligadas.
  final List<String> acoes;
  final double rendaExtra;
  final String? metaId;

  bool get vazia => custos.isEmpty && mudancaRenda == 0 && contasQueSaem.isEmpty;

  Simulacao copyWith({
    String? nome, String? quando, double? jaTem, int? pessoas, int? dias, List<CustoSimulado>? custos,
    double? mudancaRenda, List<String>? contasQueSaem, List<String>? acoes, double? rendaExtra, String? metaId,
    bool semMeta = false,
  }) =>
      Simulacao(
        id: id,
        tipo: tipo,
        nome: nome ?? this.nome,
        quando: quando ?? this.quando,
        jaTem: jaTem ?? this.jaTem,
        pessoas: pessoas ?? this.pessoas,
        dias: dias ?? this.dias,
        custos: custos ?? this.custos,
        mudancaRenda: mudancaRenda ?? this.mudancaRenda,
        contasQueSaem: contasQueSaem ?? this.contasQueSaem,
        acoes: acoes ?? this.acoes,
        rendaExtra: rendaExtra ?? this.rendaExtra,
        metaId: semMeta ? null : metaId ?? this.metaId,
      );

  /// Inclui o custo ou troca o que tem o mesmo id.
  Simulacao comCusto(CustoSimulado c) => copyWith(
      custos: custos.any((x) => x.id == c.id) ? [for (final x in custos) x.id == c.id ? c : x] : [...custos, c]);

  Map<String, dynamic> paraMapa() => {
        'id': id, 'tipo': tipo, 'nome': nome, 'quando': quando, 'tem': jaTem, 'pessoas': pessoas, 'dias': dias,
        'custos': [for (final c in custos) c.paraMapa()], 'renda': mudancaRenda, 'sai': contasQueSaem,
        'acoes': acoes, 'extra': rendaExtra, if (metaId != null) 'meta': metaId,
      };

  factory Simulacao.deMapa(Map<String, dynamic> m) => Simulacao(
        id: m['id'] as String? ?? novoId(),
        tipo: m['tipo'] as String? ?? 'outro',
        nome: m['nome'] as String? ?? 'Simulação',
        quando: m['quando'] as String,
        jaTem: lerNumero(m['tem']),
        pessoas: lerInteiro(m['pessoas'], 1).clamp(1, 99),
        dias: lerInteiro(m['dias'], 1).clamp(1, 366),
        custos: [for (final c in (m['custos'] as List? ?? const [])) CustoSimulado.deMapa((c as Map).cast())],
        mudancaRenda: lerNumero(m['renda']),
        contasQueSaem: [for (final c in (m['sai'] as List? ?? const [])) '$c'],
        acoes: [for (final c in (m['acoes'] as List? ?? const [])) '$c'],
        rendaExtra: lerNumero(m['extra']),
        metaId: m['meta'] as String?,
      );
}
