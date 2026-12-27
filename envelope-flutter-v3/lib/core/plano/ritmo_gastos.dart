/// O jeito de cada gasto variável: mensalidade, repete ou uma vez só. E o que
/// ficou acima do costume. Só lê os lançamentos; não calcula saldo.
library;

enum JeitoGasto { mensal, repete, eventual }

typedef CompraLida = ({String id, String nome, String categoria, DateTime data, double valor});

class GastoNoTempo {
  const GastoNoTempo(this.nome, this.jeito, this.compras, this.porMes);
  final String nome;
  final JeitoGasto jeito;

  /// Da mais antiga para a mais nova.
  final List<CompraLida> compras;

  /// Mensalidade: o último valor. Repete: vezes x valor. Uma vez só: a parte
  /// de cada mês observado.
  final double porMes;
  double get porVez => mediana([for (final c in compras) c.valor]);
  double get total => compras.fold(0.0, (s, c) => s + c.valor);
}

double mediana(List<double> l) {
  if (l.isEmpty) return 0;
  final o = [...l]..sort(), m = o.length ~/ 2;
  return o.length.isOdd ? o[m] : (o[m - 1] + o[m]) / 2;
}

/// "Posto Centro 2/3", "POSTO CENTRO" e "Posto Centro (nota)" são o mesmo gasto.
String nomeDoGasto(String descricao) => descricao
    .toLowerCase()
    .replaceAll(RegExp(r'\([^)]*\)?|—.*$'), ' ')
    .replaceAll(RegExp(r'[\d/.,#]+'), ' ')
    .replaceAll(RegExp(r'\b(ltda|eireli|me|epp)\b'), ' ')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

/// Compras com data, valor e sem exclusão. Conta fixa e receita ficam fora.
List<CompraLida> lerCompras(Iterable<Map<String, dynamic>> transacoes) => [
      for (final t in transacoes)
        if (t['tipo'] == 'despesa' && t['deleted_at'] == null)
          if ((DateTime.tryParse('${t['data'] ?? t['created_at']}'), (t['valor'] as num?)?.toDouble() ?? 0) case (final DateTime d, final double v) when v > 0)
            (id: '${t['id']}', nome: nomeDoGasto('${t['descricao'] ?? ''}'), categoria: '${t['envelope_id'] ?? ''}', data: DateTime.utc(d.year, d.month, d.day), valor: v),
    ]..sort((a, b) => a.data.compareTo(b.data));

String _mes(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}';

/// Meses em que a família lançou de verdade: mês quase vazio não é mês barato.
Set<String> mesesObservados(List<CompraLida> l, {int minimo = 10}) {
  final n = <String, int>{};
  for (final c in l) {
    n[_mes(c.data)] = (n[_mes(c.data)] ?? 0) + 1;
  }
  return {for (final e in n.entries) if (e.value >= minimo) e.key};
}

/// Cada compra dos últimos [meses] observados entra em um grupo, e só em um.
List<GastoNoTempo> separarGastos(List<CompraLida> todas, DateTime hoje, {int meses = 3}) {
  final obs = (mesesObservados(todas).toList()..sort()).reversed.take(meses).toSet();
  final l = [for (final c in todas) if (obs.contains(_mes(c.data)) && !c.data.isAfter(hoje)) c];
  if (l.isEmpty) return const [];
  // O mês de hoje ainda não terminou: conta só os dias que já passaram.
  final dias = obs.fold(0, (s, m) {
    final a = int.parse(m.substring(0, 4)), b = int.parse(m.substring(5));
    return s + (m == _mes(hoje) ? hoje.day : DateTime.utc(a, b + 1, 0).day);
  });
  final grupos = <String, List<CompraLida>>{};
  for (final c in l) {
    // Sem nome não dá para saber se é o mesmo gasto.
    (grupos[c.nome.isEmpty ? ' ${c.id}' : c.nome] ??= []).add(c);
  }
  return [for (final e in grupos.entries) _grupo(e.value, dias)]..sort((a, b) => b.porMes.compareTo(a.porMes));
}

GastoNoTempo _grupo(List<CompraLida> l, int dias) {
  final emMeses = {for (final c in l) _mes(c.data)}.length, nome = l.first.nome, meio = mediana([for (final c in l) c.valor]);
  final total = l.fold(0.0, (s, c) => s + c.valor);
  bool perto(double f) => l.every((c) => (c.valor - meio).abs() <= meio * f);
  final dia = [for (final c in l) c.data.day]..sort(), mesmoDia = dia.last - dia.first <= 6;
  // Com só dois meses, precisa ser o mesmo valor e quase o mesmo dia.
  final mensal = l.length <= emMeses + 1 && (emMeses >= 3 ? perto(.15) : emMeses == 2 && perto(.005) && mesmoDia);
  if (mensal) return GastoNoTempo(nome, JeitoGasto.mensal, l, l.last.valor);
  final repete = (l.length >= 3 && emMeses >= 2) || l.length >= 4;
  return GastoNoTempo(nome, repete ? JeitoGasto.repete : JeitoGasto.eventual, l, total / dias * 30);
}

typedef AcimaDoCostume = ({CompraLida compra, double costume});

/// O que passou uma vez e meia do costume entre [de] e [ate]. O costume é o do
/// mesmo gasto. Sem história dele, só entra o que passa de 9 em cada 10 compras
/// da categoria: ela mistura lanche com compra grande.
List<AcimaDoCostume> acimaDoCostume(List<CompraLida> todas, DateTime de, DateTime ate, {double folga = 20}) => [
      for (final c in todas)
        if (!c.data.isBefore(de) && !c.data.isAfter(ate))
          if (_costume(todas, c, de) case final double u when c.valor > u * 1.5 && c.valor - u >= folga) (compra: c, costume: u),
    ]..sort((a, b) => (b.compra.valor - b.costume).compareTo(a.compra.valor - a.costume));

double? _costume(List<CompraLida> todas, CompraLida c, DateTime antesDe) {
  final antes = [for (final x in todas) if (x.data.isBefore(antesDe)) x];
  final mesmo = [for (final x in antes) if (c.nome.isNotEmpty && x.nome == c.nome) x.valor];
  if (mesmo.length >= 3) return mediana(mesmo);
  final cat = [for (final x in antes) if (c.categoria.isNotEmpty && x.categoria == c.categoria) x.valor];
  if (cat.length < 10) return null;
  cat.sort();
  return c.valor > cat[(cat.length * .9).floor()] ? mediana(cat) : null;
}
