import 'plano_mensal.dart' show semAcento;

/// Palavras que não dizem qual é a loja.
const _comuns = {'supermercado', 'mercado', 'compra', 'lanche', 'ltda', 'itens'};

Set<String> _palavras(Object? s) =>
    {for (final p in semAcento(s).split(RegExp('[^a-z0-9]+'))) if (p.length >= 4 && !_comuns.contains(p)) p};

/// Compra já lançada que pode ser a mesma: até 1 dia de distância e o mesmo
/// valor, ou nome parecido com diferença só de centavos. Numa parcelada, o
/// total também conta. Num [aviso], a que ainda não tem aviso ligado vem antes
/// (duas passagens iguais no mesmo dia). Null = nada parecido, é só lançar. Quem decide é a pessoa.
Map<String, dynamic>? compraParecida(List<Map<String, dynamic>> transacoes,
    {required double valor, required DateTime dia, String descricao = '', bool admin = true, bool aviso = false}) {
  final nome = _palavras(descricao), alvo = DateTime.utc(dia.year, dia.month, dia.day);
  Map<String, dynamic>? melhor;
  var nota = double.infinity;
  for (final t in transacoes) {
    if (t['tipo'] != 'despesa' || t['deleted_at'] != null || (!admin && t['visivel_apenas_admin'] == true)) continue;
    final s = '${t['data'] ?? ''}', d = s.length < 10 ? null : DateTime.tryParse(s.substring(0, 10));
    if (d == null) continue;
    final dias = DateTime.utc(d.year, d.month, d.day).difference(alvo).inDays.abs();
    if (dias > 1) continue;
    final v = ((t['valor'] as num?) ?? 0).toDouble(), n = int.tryParse(RegExp(r'· 1/(\d+)$').firstMatch('${t['descricao'] ?? ''}')?.group(1) ?? '');
    final dif = (v - valor).abs(), igual = dif < 0.005 || (n != null && (v * n - valor).abs() <= n * 0.01);
    if (!igual && !(dif < 1 && _palavras(t['descricao']).intersection(nome).isNotEmpty)) continue;
    final x = (igual ? 0 : 10 + dif) + dias + (aviso && t['origem_ref'] != null ? 5 : 0);
    if (x < nota) (melhor, nota) = (t, x.toDouble());
  }
  return melhor;
}
