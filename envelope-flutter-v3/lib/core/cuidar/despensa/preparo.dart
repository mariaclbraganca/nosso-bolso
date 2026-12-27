/// Quanto usar de cada ingrediente, para a mesa toda e para a própria pessoa.
library;

import '../cardapio.dart';

const _medidas = {
  'un': ('unidade', 'unidades'), 'den': ('dente', 'dentes'), 'col': ('colher de sopa', 'colheres de sopa'), 'cha': ('colher de chá', 'colheres de chá'),
  'xic': ('xícara picada', 'xícaras picadas'), 'fat': ('fatia', 'fatias'), 'fol': ('folha', 'folhas'), 'fil': ('filé', 'filés'), 'pit': ('pitada', 'pitadas'),
  'con': ('concha', 'conchas'), 'pot': ('potinho', 'potinhos'),
};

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
