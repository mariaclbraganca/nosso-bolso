/// Quanto usar de cada ingrediente, para a mesa toda e para a própria pessoa.
library;

import '../cardapio.dart';
import 'comidas.dart';

const _medidas = {
  'un': ('unidade', 'unidades'), 'den': ('dente', 'dentes'), 'col': ('colher de sopa', 'colheres de sopa'), 'cha': ('colher de chá', 'colheres de chá'),
  'xic': ('xícara picada', 'xícaras picadas'), 'fat': ('fatia', 'fatias'), 'fol': ('folha', 'folhas'), 'fil': ('filé', 'filés'), 'pit': ('pitada', 'pitadas'),
  'con': ('concha', 'conchas'), 'pot': ('potinho', 'potinhos'),
};

/// Gramas de uma medida. Vale para todos, menos os de baixo, que mudam por alimento.
const _pesoMedida = {'col': 15, 'cha': 5, 'xic': 130, 'fat': 25, 'fol': 10, 'fil': 100, 'con': 100, 'pot': 170, 'den': 4, 'ml': 1};
const _pesoUm = {'arroz': 25, 'ovos': 50, 'banana': 90, 'maca': 130, 'limao': 60, 'queijo-mussarela': 20};

/// O que a balança mostra; null quando não vale pesar (pitada).
int? gramasDe(String k, double q, String m) {
  if (m == 'g') return q.round();
  final um = m == 'un' || m == 'col' ? _pesoUm[k] ?? (m == 'col' ? 15 : comidas[k]!.peso) : _pesoUm[k] ?? _pesoMedida[m];
  if (um == null || um == 0) return null;
  final g = q * um;
  return g < 20 ? g.round() : (g / 5).round() * 5;
}

String _peso(int g) => g < 1000 ? '$g g' : '${(g / 1000).toStringAsFixed(2).replaceAll(RegExp(r'\.?0+$'), '').replaceAll('.', ',')} kg';

/// "150 g (1 unidade)": primeiro o peso, depois a ajuda para quem não tem balança.
String quantoDe(String k, double q, String m, {bool semGramas = false}) {
  final g = gramasDe(k, q, m);
  if (g == null || semGramas) return quanto(q, m);
  return m == 'g' || m == 'ml' ? _peso(g) : '${_peso(g)} (${quanto(q, m)})';
}

/// "120 g", "1 e ½ unidades", "4 colheres de sopa".
String quanto(double q, String m) {
  if (m == 'g' || m == 'ml') {
    if (q < 1000) return '${q.round()} $m';
    return '${(q / 1000).toStringAsFixed(1).replaceAll('.0', '').replaceAll('.', ',')} ${m == 'g' ? 'kg' : q < 2000 ? 'litro' : 'litros'}';
  }
  final n = (q + .01).floor(), f = const {25: '¼', 50: '½', 75: '¾'}[((q - n) * 100).round()] ?? '';
  final (um, varios) = _medidas[m]!;
  return '${n == 0 ? '' : n}${n > 0 && f.isNotEmpty ? ' e ' : ''}$f ${q > 1 ? varios : um}';
}

/// Dá para cozinhar sem estes; os outros são o principal da comida.
const dispensaveis = {'cebola', 'alho', 'limao', 'alface', 'tomate', 'cenoura', 'chuchu', 'canela', 'sal'};

const _aMais = {'carne-bovina': 40.0, 'frango': .5, 'ovos': 1.0};

/// O ingrediente que ajuda os músculos, se a receita tem um.
String? proteinaDe(Receita r) => r.guia?.ing.keys.where(_aMais.containsKey).firstOrNull;

/// Quanto entra a mais no prato de quem fez força hoje. Com orientação médica, nada muda.
double extraDe(Momento m, Receita r, String k) => m.fezForca && m.freio.isEmpty && proteinaDe(r) == k ? _aMais[k]! : 0;

double minhaParte(Momento m, Receita r, String k) => r.guia!.ing[k]!.$1 + extraDe(m, r, k);
double paraTodos(Momento m, Receita r, String k, int pessoas) => r.guia!.ing[k]!.$1 * pessoas + extraDe(m, r, k);

/// Minutos de espera escritos no passo; 0 quando não há o que marcar.
int minutosDoPasso(String texto) =>
    texto.startsWith('Esta receita usa') ? 0 : int.parse(RegExp(r'(\d+) minutos?').firstMatch(texto)?.group(1) ?? '0');
