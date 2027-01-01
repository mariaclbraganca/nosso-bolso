import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/core/plano/plano_mes.dart';
import 'package:nosso_bolso_v3/core/services/boleto_nubank.dart';

void main() {
  test('Boleto novo: nome e valor do aviso', () {
    const corpo = r'EMPRESA EXEMPLO DE ENERGIA S/A - R$ 1.234,56';
    for (final t in ['Você tem um novo boleto $corpo', 'Você tem um novo boleto\n$corpo', 'Você tem um novo boleto: $corpo']) {
      expect(lerAvisoBoleto(t), (tipo: 'novo', emissor: 'EMPRESA EXEMPLO DE ENERGIA S/A', valor: 1234.56));
    }
  });

  test('Boleto pago: nome e valor, mesmo cortado pelo Android', () {
    const ini = r'Boleto pago com sucesso Seu pagamento de R$ 400,00 para EMPRESA EXEMPLO LTDA';
    for (final fim in [' foi realizado com sucesso.', '...', '']) {
      expect(lerAvisoBoleto('$ini$fim'), (tipo: 'pago', emissor: 'EMPRESA EXEMPLO LTDA', valor: 400.0));
    }
  });

  test('Fatura paga: o valor do aviso, sem dizer de qual cartão é', () {
    for (final t in [
      r'Nubank Recebemos seu pagamento no valor de R$ 1.234,56. Obrigado!',
      r'Recebemos seu pagamento no valor de R$ 1.234,56...',
      r'Pagamento recebido' '\n' r'Recebemos o seu pagamento no valor de R$ 1.234,56',
    ]) {
      expect(lerAvisoBoleto(t), (tipo: 'pago', emissor: emissorFatura, valor: 1234.56), reason: t);
    }
  });

  test('Outros avisos não são boleto', () {
    for (final t in [
      r'Compra de R$ 120,50 aprovada em Posto Exemplo para o cartão final 1234',
      r'Você enviou R$ 50,00 para Fulano.',
      r'Pagamento com NuPay aprovado R$ 11,98 em 1x no crédito',
      'Sua fatura com vencimento em 14/12 fechou. Faça o pagamento.',
      r'Empréstimo: recebemos seu pagamento no valor de R$ 100,00.',
      r'Você recebeu um pagamento no valor de R$ 100,00 de Fulano.',
      'Pagar Fulano Você tem um lembrete para hoje e está na hora de realizar o pagamento.',
      '',
    ]) {
      expect(lerAvisoBoleto(t), isNull, reason: t);
    }
  });

  test('Compra em categoria sem orçado também desconta do pode gastar', () {
    final l = LimiteMes(
      mes: '2026-12',
      receitas: const [],
      contasDoMes: const [],
      compromissos: const [],
      envelopes: const [
        {'id': 'm', 'nome_envelope': 'Mercado', 'valor_planejado': 1000},
        {'id': 'p', 'nome_envelope': 'Psicóloga', 'valor_planejado': 0},
      ],
      compras: const [
        (valor: 300, envelopeId: 'm', forma: 'pix'),
        (valor: 1400, envelopeId: 'p', forma: 'pix'),
        (valor: 50, envelopeId: null, forma: 'credito'),
      ],
    );
    expect(l.podeGastar, -750); // 1000 − 300 − 1400 − 50 sem categoria
    expect(l.foraDoOrcamento, 1400);
  });
}
