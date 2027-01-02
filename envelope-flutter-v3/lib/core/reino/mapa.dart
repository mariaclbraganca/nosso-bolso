/// O mapa da Vila: medidas e o lugar fixo de cada castelo, só pelo número.
/// Castelo nunca muda de lugar; castelo novo ocupa o próximo lugar vago.
library;

const double larguraDoMapa = 390, fy = 300, rotatoria = fy + 100, f0 = fy + 262, passoDaFila = 256;

class Lugar {
  const Lugar(this.x, this.y, this.tam, {this.direita = false});
  final double x, y, tam;
  final bool direita;
}

Lugar lugar(int i) {
  if (i == 0) return const Lugar(195, fy, 1.14);
  final fila = (i - 1) ~/ 2, direita = (i - 1).isOdd;
  return Lugar(direita ? 296 : 94, f0 + fila * passoDaFila + (direita ? 30 : 0), .9, direita: direita);
}

/// Quantos lugares o mapa mostra: sempre fileiras inteiras, no mínimo quatro.
int lugaresNoMapa(int castelos) {
  final filas = ((castelos - 1) / 2).ceil();
  return (filas < 4 ? 4 : filas) * 2 + 1;
}

double alturaDoMapa(int castelos) {
  final filas = (lugaresNoMapa(castelos) - 1) ~/ 2;
  return f0 + (filas - 1) * passoDaFila + 30 + 110;
}
