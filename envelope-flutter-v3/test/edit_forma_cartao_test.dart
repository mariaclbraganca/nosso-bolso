import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/core/plano/cartoes.dart';
import 'package:nosso_bolso_v3/screens/extrato/edit_forma_cartao.dart';

void main() {
  const arua = Cartao(id: 'c-arua', nome: 'Aruã', diaFechamento: 30, diaVencimento: 7, principal: true);
  const alanna = Cartao(id: 'c-alanna', nome: 'Alanna', diaFechamento: 5, diaVencimento: 14, principal: false);
  const cs = [arua, alanna];

  test('Trocar o cartão do crédito manda o cartão novo', () {
    final o = {'forma_pagamento': 'credito', 'cartao_id': 'c-arua'};
    expect(camposFormaCartao(original: o, forma: 'credito', cartaoId: 'c-alanna', cartoes: cs), {'cartao_id': 'c-alanna'});
  });

  test('Sem mudança não manda nada', () {
    final o = {'forma_pagamento': 'credito', 'cartao_id': 'c-arua'};
    expect(camposFormaCartao(original: o, forma: 'credito', cartaoId: 'c-arua', cartoes: cs), isEmpty);
  });

  test('Crédito para Pix manda só a forma (servidor limpa o cartão)', () {
    final o = {'forma_pagamento': 'credito', 'cartao_id': 'c-arua'};
    expect(camposFormaCartao(original: o, forma: 'pix', cartaoId: 'c-arua', cartoes: cs), {'forma_pagamento': 'pix'});
  });

  test('Pix para crédito no cartão da Alanna', () {
    final o = {'forma_pagamento': 'pix', 'cartao_id': null};
    expect(camposFormaCartao(original: o, forma: 'credito', cartaoId: 'c-alanna', cartoes: cs),
        {'forma_pagamento': 'credito', 'cartao_id': 'c-alanna'});
  });
}
