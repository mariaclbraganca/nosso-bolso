/// Lista de contas do mês (fixos e boletos juntos) e o próximo boleto recorrente.
library;

/// Boleto do mês seguinte para uma conta recorrente (mesmo dia, limitado
/// ao último dia do mês: 31/01 → 28/02). Null se já existe um com o mesmo nome.
Map<String, dynamic>? proximoBoletoRecorrente(Map<String, dynamic> conta, List<Map<String, dynamic>> contasMesSeguinte) {
  if (conta['recorrente'] != true) return null;
  final venc = DateTime.tryParse(conta['vencimento'] as String? ?? '');
  if (venc == null) return null;
  if (contasMesSeguinte.any((c) => c['nome'] == conta['nome'])) return null;
  final ultimoDia = DateTime(venc.year, venc.month + 2, 0).day;
  final prox = DateTime(venc.year, venc.month + 1, venc.day > ultimoDia ? ultimoDia : venc.day);
  return {
    'familia_id': conta['familia_id'],
    'nome': conta['nome'],
    'valor': conta['valor'],
    'categoria': conta['categoria'] ?? 'outro',
    'vencimento': '${prox.year}-${prox.month.toString().padLeft(2, '0')}-${prox.day.toString().padLeft(2, '0')}',
    'observacao': conta['observacao'] ?? '',
    'recorrente': true,
  };
}

/// Dia do mês em que a conta vence (fixo: dia_vencimento; boleto: data).
int diaDaConta(Map<String, dynamic> c) => c['origem'] == 'fixo'
    ? (c['dia_vencimento'] as int?) ?? 99
    : DateTime.tryParse(c['vencimento'] as String? ?? '')?.day ?? 99;

/// Fixos e boletos numa lista só: pendentes primeiro, por dia de vencimento.
List<Map<String, dynamic>> juntarContas(List<Map<String, dynamic>> fixos, List<Map<String, dynamic>> boletos) {
  final todas = [
    for (final f in fixos) {...f, 'origem': 'fixo'},
    for (final b in boletos) {...b, 'origem': 'boleto'},
  ];
  todas.sort((a, b) {
    final pa = a['pago'] == true ? 1 : 0, pb = b['pago'] == true ? 1 : 0;
    return pa != pb ? pa - pb : diaDaConta(a).compareTo(diaDaConta(b));
  });
  return todas;
}

/// Data 'YYYY-MM-DD' do dia no mês (31 em fevereiro vira o último dia).
String dataNoMes(String mes, int dia) {
  final ultimo = DateTime(int.parse(mes.substring(0, 4)), int.parse(mes.substring(5, 7)) + 1, 0).day;
  return '$mes-${(dia < ultimo ? dia : ultimo).toString().padLeft(2, '0')}';
}

enum SituacaoConta { emDia, venceHoje, atrasada }

/// Compara a data inteira: a conta de janeiro não está atrasada em dezembro.
/// Sem mês guardado, vale o mês de hoje.
SituacaoConta situacaoDaConta(Map<String, dynamic> fixo, DateTime hoje) {
  final dia = fixo['dia_vencimento'];
  if (fixo['pago'] == true || dia is! int) return SituacaoConta.emDia;
  final mesHoje = '${hoje.year}-${hoje.month.toString().padLeft(2, '0')}';
  final guardado = '${fixo['mes'] ?? ''}';
  final mes = guardado.length >= 7 ? guardado.substring(0, 7) : mesHoje;
  final c = dataNoMes(mes, dia).compareTo('$mesHoje-${hoje.day.toString().padLeft(2, '0')}');
  return c < 0 ? SituacaoConta.atrasada : c == 0 ? SituacaoConta.venceHoje : SituacaoConta.emDia;
}
