import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/core/plano/cartoes.dart';
import 'package:nosso_bolso_v3/screens/extrato/edit_forma_cartao.dart';

void main() {
  const azul = Cartao(id: 'c-azul', nome: 'Azul', diaFechamento: 30, diaVencimento: 7, principal: true);
  const bia = Cartao(id: 'c-bia', nome: 'Bia', diaFechamento: 5, diaVencimento: 14, principal: false);
  const cs = [azul, bia];

  test('Trocar o cartão do crédito manda o cartão novo', () {
    final o = {'forma_pagamento': 'credito', 'cartao_id': 'c-azul'};
    expect(camposFormaCartao(original: o, forma: 'credito', cartaoId: 'c-bia', cartoes: cs), {'cartao_id': 'c-bia'});
  });

  test('Sem mudança não manda nada', () {
    final o = {'forma_pagamento': 'credito', 'cartao_id': 'c-azul'};
    expect(camposFormaCartao(original: o, forma: 'credito', cartaoId: 'c-azul', cartoes: cs), isEmpty);
  });

  test('Crédito para Pix manda só a forma (servidor limpa o cartão)', () {
    final o = {'forma_pagamento': 'credito', 'cartao_id': 'c-azul'};
    expect(camposFormaCartao(original: o, forma: 'pix', cartaoId: 'c-azul', cartoes: cs), {'forma_pagamento': 'pix'});
  });

  test('Pix para crédito no cartão da Bia', () {
    final o = {'forma_pagamento': 'pix', 'cartao_id': null};
    expect(camposFormaCartao(original: o, forma: 'credito', cartaoId: 'c-bia', cartoes: cs),
        {'forma_pagamento': 'credito', 'cartao_id': 'c-bia'});
  });
}
