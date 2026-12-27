part of 'plano_mensal.dart';

/// Contas do plano: fixos e boletos do mês, sem as faturas, por vencimento.
List<Map<String, dynamic>> contasDoPlano(
    List<Map<String, dynamic>> fixos, List<Map<String, dynamic>> boletos, Map<String, dynamic> detalhes) {
  final contas = [
    for (final c in juntarContas(fixos, boletos))
      if (!ehContaDeFatura(c))
        if (detalhes[(c['id'] ?? c['_id']).toString()] case final Map d)
          {...c, 'planejado': d['planejado'], 'boleto': d['boleto'], 'pago_info': d['pago']}
        else
          c,
  ];
  return contas..sort((a, b) => diaDaConta(a).compareTo(diaDaConta(b)));
}

String semAcento(Object? s) {
  const de = 'áàâãéêíóôõúç', para = 'aaaaeeiooouc';
  var t = (s?.toString() ?? '').toLowerCase().trim();
  for (var i = 0; i < de.length; i++) {
    t = t.replaceAll(de[i], para[i]);
  }
  return t;
}

/// De onde veio o valor de uma conta de consumo (energia, água, gás) que ainda
/// não tem boleto. Null = valor certo ou escolhido pela pessoa.
String? comoFoiEstimada(Map<String, dynamic> conta, List<Map<String, dynamic>> todosFixos) {
  if (conta['pago'] == true || conta['boleto'] != null) return null;
  if (!const {'energia', 'luz', 'agua', 'gas'}.contains(semAcento(conta['nome']))) return null;
  final antes = [
    for (final f in todosFixos)
      if (f['deleted_at'] == null && f['nome'] == conta['nome'] && (f['mes'] as String).compareTo(conta['mes'] as String? ?? '') < 0) f,
  ]..sort((a, b) => (a['mes'] as String).compareTo(b['mes'] as String));
  if (antes.isEmpty) return null;
  final ultimas = antes.length > 3 ? antes.sublist(antes.length - 3) : antes;
  bool igual(double v) => (v - _n(conta['valor'])).abs() < 0.01;
  if (igual(ultimas.fold(0.0, (s, f) => s + _n(f['valor'])) / ultimas.length)) return 'média das últimas contas';
  return igual(_n(ultimas.last['valor'])) ? 'valor da última conta' : null;
}
