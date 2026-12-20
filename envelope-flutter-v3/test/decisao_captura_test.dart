import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/core/services/decisao_captura.dart';
import 'package:nosso_bolso_v3/core/services/gemini_decision_service.dart';

void main() {
  test('categorias da nota viram ids aceitos pela API, sem repetir', () {
    final ids = GeminiDecisionService.idsPara(DecisaoCaptura.categorias);
    expect(ids.length, DecisaoCaptura.categorias.length);
    expect(ids.keys.every((k) => RegExp(r'^[a-z0-9_]+$').hasMatch(k)), isTrue);
    expect(ids['higiene_pessoal'], 'Higiene Pessoal');
  });
}
