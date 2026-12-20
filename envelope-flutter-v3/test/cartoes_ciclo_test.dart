import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/core/plano/cartoes.dart';
import 'package:nosso_bolso_v3/core/plano/fatura_cartao.dart';
import 'package:nosso_bolso_v3/core/providers/plano_provider.dart';

void main() {
  const nubank = Cartao(id: 'n', nome: 'Nubank', diaFechamento: 30, diaVencimento: 7, principal: true);
  const alanna = Cartao(id: 'a', nome: 'Cartão Alanna', diaFechamento: 7, diaVencimento: 14);

  test('Nubank: fecha 30, vence 7 do mês seguinte', () {
    expect(nubank.ciclo('2027-01'), (ini: '2026-11-30', fim: '2026-12-30'));
    expect(nubank.mesVencDaCompra('2026-12-20'), '2027-01');
    expect(nubank.mesVencDaCompra('2026-12-30'), '2027-02'); // dia do fechamento vai para a próxima
    expect(nubank.mesVencDaCompra('2026-11-30'), '2027-01');
    expect(nubank.vencimento('2027-01'), '2027-01-07');
  });

  test('Nubank em fevereiro: fecha no último dia', () {
    expect(nubank.ciclo('2027-03'), (ini: '2027-01-30', fim: '2027-02-28'));
  });

  test('Alanna: fecha 7, vence 14 do mesmo mês', () {
    expect(alanna.ciclo('2027-01'), (ini: '2026-12-07', fim: '2027-01-07'));
    expect(alanna.mesVencDaCompra('2026-12-09'), '2027-01');
    expect(alanna.mesVencDaCompra('2026-12-06'), '2026-12');
    expect(alanna.mesVencDaCompra('2027-01-07'), '2027-02');
    expect(alanna.vencimento('2027-01'), '2027-01-14');
  });

  test('Total da fatura soma só o ciclo do cartão; parcelas só no principal', () {
    CompraCartao c(String cartao, String data, double v) =>
        (id: null, cartaoId: cartao, data: data, valor: v, descricao: '', usuarioId: null, envelopeId: null, pendente: false);
    final compras = [c('n', '2026-12-01', 100), c('n', '2026-12-30', 50), c('a', '2026-12-09', 18), c('a', '2026-12-07', 4.3)];
    expect(totalDaFatura(nubank, '2027-01', compras, 633.73), closeTo(733.73, 0.001));
    expect(totalDaFatura(alanna, '2027-01', compras, 633.73), closeTo(22.3, 0.001));
  });

  test('Fatura aberta hoje', () {
    expect(mesDaFaturaAberta(nubank, DateTime(2026, 12, 20)), '2027-01');
    expect(mesDaFaturaAberta(alanna, DateTime(2026, 12, 20)), '2027-01');
    expect(mesDaFaturaAberta(alanna, DateTime(2027, 1, 10)), '2027-02');
  });

  test('limite do mês: compra no cartão da Alanna não entra na fatura do Nubank', () {
    final t = {'envelope_id': 'lazer', 'forma_pagamento': 'credito', 'cartao_id': 'a'};
    expect(formaDaDespesa(t, {'va'}, cartoesOutros: {'a'}), 'outro_cartao');
    expect(formaDaDespesa({...t, 'cartao_id': 'n'}, {'va'}, cartoesOutros: {'a'}), 'credito');
    expect(formaDaDespesa({'envelope_id': 'calanna'}, {'va'}, idsOutroCartao: {'calanna'}), 'outro_cartao');
    expect(formaDaDespesa({'envelope_id': 'va', 'cartao_id': 'a'}, {'va'}, cartoesOutros: {'a'}), 'va');
    expect(formaDaDespesa({'envelope_id': 'x', 'forma_pagamento': 'pix'}, {'va'}), 'pix');
  });

  test('parcelas fecham o total exato (1ª leva o centavo)', () {
    for (final (total, n) in [(100.0, 3), (200.0, 3), (99.99, 7), (1234.56, 12), (50.0, 1)]) {
      final soma = ((primeiraParcela(total, n) + (n - 1) * valorParcela(total, n)) * 100).round();
      expect(soma, (total * 100).round(), reason: '$total em ${n}x');
    }
    expect(primeiraParcela(100, 3), 33.34);
    expect(primeiraParcela(200, 3), 66.66);
  });
}
