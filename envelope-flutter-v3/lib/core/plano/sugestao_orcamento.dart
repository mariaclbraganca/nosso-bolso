import 'fatura_cartao.dart' show somarMeses;

/// O que a família fez em cada categoria: os 3 meses fechados antes do mês
/// planejado e o mês atual até agora. Números exatos (a IA não faz conta).
class ResumoCategoria {
  const ResumoCategoria({
    required this.id,
    required this.nome,
    required this.orcado,
    required this.meses,
    required this.gastoMesAtual,
  });
  final String id;
  final String nome;
  final double orcado;

  /// Gasto em cada um dos 3 meses anteriores (do mais antigo ao mais recente).
  final List<double> meses;
  final double gastoMesAtual;

  double get media => meses.fold(0.0, (s, v) => s + v) / meses.length;
  int get vezesPassou => orcado <= 0 ? 0 : meses.where((v) => v > orcado).length;

  Map<String, dynamic> paraIa() => {
        'id': id,
        'categoria': nome,
        'orcado_atual': orcado,
        'gasto_3_meses': [for (final v in meses) _r(v)],
        'media_3_meses': _r(media),
        'gasto_mes_atual_ate_agora': _r(gastoMesAtual),
        'meses_que_passou_do_orcado': vezesPassou,
      };
}

typedef SugestaoCategoria = ({String id, double valor, String motivo});

double _r(double v) => (v * 100).round() / 100;

/// Arredonda para cima, de 10 em 10 (orçamento redondo, fácil de lembrar).
double arredondar10(double v) => v <= 0 ? 0 : (v / 10).ceil() * 10.0;

/// Monta o resumo de cada categoria a partir das despesas (sem as apagadas).
List<ResumoCategoria> resumirCategorias({
  required List<Map<String, dynamic>> envelopes,
  required List<Map<String, dynamic>> transacoes,
  required String mes,
}) {
  final anteriores = [for (var k = 3; k >= 1; k--) somarMeses(mes, -k)];
  final gasto = <String, Map<String, double>>{};
  for (final t in transacoes) {
    if (t['deleted_at'] != null || t['tipo'] != 'despesa' || t['envelope_id'] == null) continue;
    final d = t['data']?.toString() ?? '';
    if (d.length < 7) continue;
    final porMes = gasto.putIfAbsent(t['envelope_id'] as String, () => {});
    porMes[d.substring(0, 7)] = (porMes[d.substring(0, 7)] ?? 0) + ((t['valor'] as num?)?.toDouble() ?? 0);
  }
  return [
    for (final e in envelopes)
      ResumoCategoria(
        id: e['id'] as String,
        nome: (e['nome_envelope'] as String?) ?? 'Categoria',
        orcado: ((e['valor_planejado'] as num?) ?? 0).toDouble(),
        meses: [for (final m in anteriores) gasto[e['id']]?[m] ?? 0],
        gastoMesAtual: gasto[e['id']]?[mes] ?? 0,
      ),
  ];
}

/// Sugestão sem IA (plano B): a média dos 3 meses, arredondada. Categoria
/// sem gasto nenhum mantém o orçado de hoje.
List<SugestaoCategoria> sugestaoSemIa(List<ResumoCategoria> resumos) => [
      for (final r in resumos)
        if (r.media > 0)
          (id: r.id, valor: arredondar10(r.media), motivo: 'Média dos últimos 3 meses.')
        else
          (id: r.id, valor: r.orcado, motivo: 'Sem gastos nos últimos 3 meses: mantém o orçado.'),
    ];

/// Confere a resposta da IA: só categorias conhecidas, valores >= 0 e
/// redondos; categoria que a IA esqueceu recebe a sugestão sem IA.
List<SugestaoCategoria> validarSugestaoIa(List<ResumoCategoria> resumos, Object? resposta) {
  final itens = resposta is List ? resposta : const [];
  final daIa = <String, SugestaoCategoria>{};
  for (final i in itens) {
    if (i is! Map) continue;
    final id = i['id']?.toString();
    final v = (i['valor'] is num) ? (i['valor'] as num).toDouble() : double.tryParse('${i['valor']}');
    if (id == null || v == null || v < 0 || v.isNaN) continue;
    final motivo = (i['motivo']?.toString() ?? '').trim();
    daIa[id] = (id: id, valor: arredondar10(v), motivo: motivo.isEmpty ? 'Sugestão do Astrix.' : motivo);
  }
  final semIa = {for (final s in sugestaoSemIa(resumos)) s.id: s};
  return [for (final r in resumos) daIa[r.id] ?? semIa[r.id]!];
}

/// Aviso calculado pelo app (não pela IA): a soma passa do que dá para gastar?
String? avisoDoTotal(List<SugestaoCategoria> sugestoes, double disponivel) {
  final soma = sugestoes.fold(0.0, (s, x) => s + x.valor);
  if (disponivel <= 0 || soma <= disponivel) return null;
  final passa = soma - disponivel;
  return 'A soma das sugestões passa em R\$ ${passa.toStringAsFixed(2).replaceAll('.', ',')} '
      'do que sobra para as categorias. Escolha onde cortar antes de salvar.';
}
