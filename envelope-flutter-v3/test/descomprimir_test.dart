import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/core/cuidar/descomprimir_io.dart' as celular;
import 'package:nosso_bolso_v3/core/cuidar/descomprimir_web.dart' as navegador;

/// O navegador precisa ler o mesmo que o celular, até com o fim cortado.
void main() {
  final textos = [for (var n = 0; n < 40; n++) List.generate(n * 700, (i) => (i * 31 + i ~/ 7 * n) % 251)];
  test('inteiro: igual nos dois', () {
    for (final t in textos) {
      final z = zlib.encode(t);
      expect(navegador.descomprimir(z), t);
      expect(celular.descomprimir(z), t);
    }
  });
  test('cortado ou estragado não derruba, e aproveita o começo', () {
    final t = textos.last, z = zlib.encode(t);
    for (final corte in [0, 1, 2, 3, 50, z.length ~/ 2, z.length - 5]) {
      final r = navegador.descomprimir(z.sublist(0, corte));
      expect(t.take(r.length), r);
    }
    expect(navegador.descomprimir(z.sublist(0, z.length - 5)).length, greaterThan(t.length ~/ 2));
    expect(() => navegador.descomprimir(List.filled(300, 255)), returnsNormally);
  });
}
