/// Tira do texto do laudo só os marcadores que o app conhece e a data da
/// coleta. Nome, documento e médico nem são lidos. Na dúvida, marca para conferir.
library;

import 'alimentos.dart' show limpar;
import 'exames.dart';

class LaudoLido {
  const LaudoLido(this.data, this.itens, this.duvidas);
  final DateTime? data;
  final Map<String, Resultado> itens;
  final Set<String> duvidas;
}

final _nomes = <String, RegExp>{
  'ferr': RegExp(r'\bferritina\b'),
  'hemo': RegExp(r'\bhemoglobina\b(?!\s*(?:glic|a1c|corpuscular|globular|media|a\s*1))'),
  'vitd': RegExp(r'\b(?:vitamina d\b(?!\s*1[, ]?25)|25[ -]*(?:oh|hidroxi)[ -]*(?:vitamina d|colecalciferol)?)'),
  'b12': RegExp(r'\b(?:vitamina b ?-?12|cianocobalamina|cobalamina)\b'),
  'fola': RegExp(r'\b(?:acido folico|folato)\b'),
  'glic': RegExp(r'\b(?:hemoglobina glic(?:ada|osilada)|hba1c|hb a1c|a1c)\b'),
  'ldl': RegExp(r'(?<!v)\bldl\b'),
  'magn': RegExp(r'\bmagnesio\b'),
  'pota': RegExp(r'\bpotassio\b'),
  'calc': RegExp(r'\bcalcio\b(?!\s*(?:ion|urin))'),
  'crea': RegExp(r'\bcreatinina\b(?!\s*(?:urin|na urina|clear))'),
};
final _unidades = <String, RegExp>{
  'ferr': RegExp(r'^(?:ng ?/ ?ml|[uµμ]g ?/ ?l|mcg ?/ ?l)'), 'hemo': RegExp(r'^g ?(?:/ ?dl|%)'), 'vitd': RegExp(r'^ng ?/ ?ml'), 'b12': RegExp(r'^(?:pg ?/ ?ml|ng ?/ ?l)'),
  'fola': RegExp(r'^ng ?/ ?ml'), 'glic': RegExp(r'^%'), 'ldl': RegExp(r'^mg ?/ ?dl'), 'magn': RegExp(r'^mg ?/ ?dl'), 'pota': RegExp(r'^(?:meq|mmol) ?/ ?l'),
  'calc': RegExp(r'^mg ?/ ?dl'), 'crea': RegExp(r'^mg ?/ ?dl'),
};

/// Fora destes limites é quase certo que o número lido é outro.
const _possivel = <String, (double, double)>{
  'ferr': (1, 5000), 'hemo': (3, 25), 'vitd': (2, 200), 'b12': (30, 4000), 'fola': (.5, 50), 'glic': (3, 20), 'ldl': (10, 500), 'magn': (.5, 6), 'pota': (1.5, 9), 'calc': (4, 18), 'crea': (.1, 20),
};
const _n = r'(\d{1,3}(?:\.\d{3})+(?:,\d+)?|\d+(?:[.,]\d+)?)';
final _numero = RegExp(_n);
final _faixa = RegExp('$_n\\s*(?:a|ate|-|–|e)\\s*$_n');
final _ate = RegExp('(?:ate|<=?|inferior(?:es)? a|menor(?:es)? (?:que|do que|ou igual a)|abaixo de)\\s*$_n');
final _desde = RegExp('(?:>=?|superior(?:es)? a|maior(?:es)? (?:que|do que|ou igual a)|acima de)\\s*$_n');
final _referencia = RegExp(r'referencia|\bv\.? ?r\.?\b|desejavel|normal|otimo|adultos?|mulher|homem|feminino|masculino');
/// Rodapé do exame: registro de quem assina, telefone e código não são resultado.
final _rodape = RegExp(r'assinado|responsavel|\bcr(?:bm|m|f|bio)\b|\bhash\b|atendimento|resultados? anterior|historico|laudo evolutivo');
/// Idade na referência ("abaixo de 60 anos") não é limite do exame.
final _idade = RegExp(r'(?:(?:abaixo|acima|maiores|menores|ate|a partir|superior|inferior|entre)(?: de| a)? )?\d+(?: (?:a|e) \d+)? anos');
final _data = RegExp(r'(\d{2})[/.-](\d{2})[/.-](\d{4})');

double? _ler(String t) {
  final milhar = RegExp(r'^\d{1,3}(?:\.\d{3})+(?:,\d+)?$').hasMatch(t);
  return double.tryParse(milhar ? t.replaceAll('.', '').replaceAll(',', '.') : t.replaceAll(',', '.'));
}

DateTime? _coleta(List<String> linhas, DateTime hoje) {
  DateTime? de(String l) {
    for (final m in _data.allMatches(l)) {
      final a = int.parse(m[3]!), b = int.parse(m[2]!), d = int.parse(m[1]!), x = DateTime(a, b, d);
      if (x.month == b && x.day == d && a > 1990 && !x.isAfter(hoje)) return x;
    }
    return null;
  }

  for (final chave in [RegExp('colet'), RegExp('entrada|atendimento|cadastro|requisi'), RegExp('emiss|emitid|liberad')]) {
    for (final (k, l) in linhas.indexed) {
      final m = chave.firstMatch(l);
      if (m == null || l.contains('nasc') && l.indexOf('nasc') > m.start && de(l.substring(m.start, l.indexOf('nasc'))) == null) continue;
      final d = de(l.substring(m.start)) ?? (k + 1 < linhas.length && !linhas[k + 1].contains('nasc') ? de(linhas[k + 1]) : null);
      if (d != null) return d;
    }
  }
  return null;
}

LaudoLido lerLaudo(String texto, DateTime hoje) {
  final linhas = [for (final l in limpar(texto).split('\n')) if (l.trim().isNotEmpty) l.replaceAll(RegExp(r'\s+|\.{3,}|_{3,}'), ' ').trim()];
  final itens = <String, Resultado>{}, duvidas = <String>{};
  // Onde começa cada marcador: um termina onde o outro começa.
  final pontos = <(int, int, String)>[
    for (final (k, l) in linhas.indexed)
      for (final e in _nomes.entries)
        for (final m in e.value.allMatches(l)) (k, m.end, e.key),
  ];
  for (final (linha, fim, k) in pontos) {
    final achado = _deCima(k, linhas, linha, fim, pontos) ?? _doTrecho(k, _trecho(linhas, linha, fim, pontos, k));
    if (achado == null) continue;
    final (r, certo) = achado;
    final antes = itens[k];
    if (antes == null) {
      itens[k] = r;
      if (!certo) duvidas.add(k);
    } else if (antes.valor != r.valor) {
      duvidas.add(k); // apareceu duas vezes com números diferentes
    }
  }
  return LaudoLido(_coleta(linhas, hoje), itens, duvidas);
}

/// Em alguns laudos o número sai na linha de cima do nome, logo depois do
/// cabeçalho da tabela. Só vale com a unidade certa e o nome sozinho na linha.
(Resultado, bool)? _deCima(String k, List<String> linhas, int linha, int fim, List<(int, int, String)> pontos) {
  if (linha < 2 || _numero.hasMatch(linhas[linha].substring(fim)) || pontos.any((p) => p.$1 == linha - 1)) return null;
  final n = _numero.matchAsPrefix(linhas[linha - 1]);
  if (n == null || !linhas[linha - 2].startsWith('resultado') || !_unidades[k]!.hasMatch(linhas[linha - 1].substring(n.end).trimLeft())) return null;
  return _doTrecho(k, linhas[linha - 1]);
}

String _trecho(List<String> linhas, int linha, int fim, List<(int, int, String)> pontos, String k) {
  final s = StringBuffer(linhas[linha].substring(fim));
  for (var i = linha + 1; i < linhas.length && i <= linha + 8; i++) {
    if (pontos.any((p) => p.$1 == i && p.$3 != k) || _rodape.hasMatch(linhas[i])) break;
    s.write('\n${linhas[i]}');
  }
  return s.toString();
}

(Resultado, bool)? _doTrecho(String k, String t) {
  final un = _unidades[k]!;
  final (min, max) = _possivel[k]!;
  double? valor;
  var fimValor = 0, certo = false;
  // O resultado é o primeiro número seguido da unidade, antes da referência.
  for (final m in _numero.allMatches(t)) {
    final antes = t.substring(0, m.start), depois = t.substring(m.end).trimLeft();
    if (_referencia.hasMatch(antes) && valor == null && !antes.contains('resultado')) break;
    if (_data.matchAsPrefix(t, m.start) != null || RegExp(r'^(?:[/:]\d|anos|horas?\b)').hasMatch(depois)) continue;
    if (RegExp(r'^(?:a|ate|-|–)\s*\d').hasMatch(depois)) break; // já é a faixa
    final v = _ler(m[1]!);
    if (v == null || v < min || v > max) continue;
    final comUnidade = un.hasMatch(depois);
    if (valor == null || comUnidade) {
      valor = v;
      fimValor = m.end;
      certo = comUnidade || RegExp(r'^\s*[:=]?\s*$').hasMatch(antes) && !RegExp(r'^(?:[a-zµμ]+ ?/|%)').hasMatch(depois);
    }
    if (comUnidade) break;
  }
  if (valor == null) return null;
  final resto = t.substring(fimValor).replaceAll(_idade, ' ');
  double? de, ate;
  // Vale a primeira referência escrita: as seguintes são de grupos de risco.
  final f = _faixa.allMatches(resto).where((m) {
    final a = _ler(m[1]!), b = _ler(m[2]!);
    return a != null && b != null && a < b && a >= min / 10 && b <= max * 2;
  }).firstOrNull;
  final a = _ate.firstMatch(resto), d = _desde.firstMatch(resto);
  final primeiro = [f, a, d].nonNulls.fold<RegExpMatch?>(null, (x, m) => x == null || m.start < x.start ? m : x);
  if (primeiro == null) {
  } else if (primeiro == f) {
    (de, ate) = (_ler(f![1]!), _ler(f[2]!));
  } else if (primeiro == a) {
    ate = _ler(a![1]!);
    // "Inferior a 5,7" com resultado 5,7: já passou.
    if (ate == valor && RegExp(r'^(?:inferior|abaixo|<(?!=)|menor(?:es)? (?:que|do))').hasMatch(a[0]!)) ate = _degrau(a[1]!);
  } else {
    de = _ler(d![1]!);
  }
  // Tabela de meta por risco: quem sabe o risco é o médico.
  if (k == 'ldl' && RegExp(r'\brisco\b').hasMatch(resto)) (de, ate) = (null, null);
  final varias = RegExp(r'mulher|homem|feminin|masculin|crianc|gestante|risco|jejum').hasMatch(resto) && _numero.allMatches(resto).length > 3;
  if (de == null && ate == null) {
    (de, ate) = (marcadores[k]!.de, marcadores[k]!.ate);
    certo = false;
  }
  return (Resultado(valor, de: de, ate: ate, unidade: marcadores[k]!.unidade), certo && !varias);
}

/// O número logo abaixo, na mesma precisão: 5,7 vira 5,6.
double _degrau(String t) {
  final casas = t.contains(',') ? t.split(',').last.length : 0, passo = [1, .1, .01, .001][casas.clamp(0, 3)];
  return double.parse((_ler(t)! - passo).toStringAsFixed(casas));
}
