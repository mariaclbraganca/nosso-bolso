import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/core/plano/resumo_mes.dart';

void main() {
  final txs = <Map<String, dynamic>>[
    {'tipo': 'receita', 'valor': 3000.0, 'data': '2026-10-05'},
    {'tipo': 'despesa', 'valor': 1000.0, 'data': '2026-10-10'},
    // Lançamento gerado ao pagar o fixo: não soma de novo (a conta vem da lista).
    {'tipo': 'despesa_fixa', 'valor': 800.0, 'data': '2026-10-07', 'descricao': 'Aluguel (fixo 2026-10)'},
    {'tipo': 'despesa', 'valor': 50.0, 'data': '2026-11-02'}, // outro mês
    {'tipo': 'despesa', 'valor': 70.0, 'data': '2026-10-03', 'deleted_at': '2026-10-04'},
  ];
  final contas = <Map<String, dynamic>>[
    {'nome': 'Aluguel', 'valor': 800.0, 'pago': true},
    {'nome': 'Energia', 'valor': 300.0, 'pago': true}, // paga sem lançamento
    {'nome': 'Internet', 'valor': 100.0, 'pago': false, 'valor_pago': 40.0}, // paga em parte
    {'nome': 'Gás', 'valor': 90.0, 'pago': false},
    {'nome': 'Fatura Aruã', 'valor': 7000.0, 'pago': true},
    {'nome': 'Cartão Alanna', 'valor': 300.0, 'pago': true},
  ];

  test('Resumo: gasto = compras + contas pagas, sem faturas de cartão', () {
    final r = calcularResumoMes(transacoes: txs, mes: '2026-10', contas: contas, nomesCartoes: ['Nubank', 'Cartão Alanna']);
    expect(r.ganho, 3000);
    expect(r.compras, 1000);
    expect(r.contasPagas, 1140); // 800 + 300 + 40
    expect(r.gasto, 2140);
    expect(r.sobrando, 860);
  });

  test('Conta com nome de cartão ou começando com "Fatura" é fatura', () {
    expect(ehContaDeCartao({'nome': 'Fatura Nubank'}, const []), isTrue);
    expect(ehContaDeCartao({'nome': 'cartao alanna'}, ['Cartão Alanna']), isTrue);
    expect(ehContaDeCartao({'nome': 'Condomínio'}, ['Cartão Alanna']), isFalse);
  });
}
