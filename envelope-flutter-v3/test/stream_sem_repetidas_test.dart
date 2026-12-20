import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/core/providers/transacoes_provider.dart';

void main() {
  test('lançamento repetido pelo Realtime aparece uma vez só', () {
    final rows = [
      {'id': 'a', 'valor': 300},
      {'id': 'b', 'valor': 200},
      {'id': 'a', 'valor': 300},
    ];
    expect(semRepetidas(rows).map((r) => r['id']), ['a', 'b']);
  });
}
