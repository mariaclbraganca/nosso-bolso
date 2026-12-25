import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/core/plano/plano_mes.dart';

/// Gabarito com números inventados; as contas foram refeitas à parte.
void main() {
  final receitas = <Map<String, dynamic>>[
    {'nome': 'Salário', 'valor': 5200.00, 'tipo': 'dinheiro'},
    {'nome': 'Vale alimentação', 'valor': 700.00, 'tipo': 'vale'},
    {'nome': 'Aluguel da casa', 'valor': 1000.00, 'tipo': 'eventual', 'recebido': false},
  ];
  final contasOut = <Map<String, dynamic>>[
    for (final (n, v) in const [
      ('Aluguel do apartamento', 1800.00), ('Plano de saúde', 700.00), ('Condomínio', 500.00), ('Curso', 450.00),
      ('Cartão Bia', 300.00), ('Contador', 150.00), ('Internet', 110.50), ('Água', 40.00),
    ])
      {'nome': n, 'valor': v, 'recorrente': true},
    {'nome': 'Resto da fatura', 'valor': 1500.25, 'recorrente': false},
    {'nome': 'Imposto 10/10', 'valor': 250.75, 'recorrente': false},
  ];
  final compromissos = <Map<String, dynamic>>[
    for (final (d, v, a, t) in const [
      ('Oficina', 450.10, 2, 3), ('Sofá', 380.00, 6, 6), ('Dentista', 320.00, 3, 5),
      ('Passagem', 280.30, 6, 6), ('Geladeira', 150.40, 7, 10), ('Hotel', 130.20, 6, 6),
      ('Luminária', 80.00, 2, 2), ('Fone', 60.50, 2, 12), ('Livros', 55.25, 4, 5), ('Tênis', 45.15, 2, 2),
    ])
      {'descricao': d, 'valor': v, 'mes_fatura': '2026-11', 'parcela_atual': a, 'total_parcelas': t},
    for (final (d, v) in const [('Aplicativo', 100.10), ('Streaming', 50.20), ('Seguro', 40.30)])
      {'descricao': d, 'valor': v, 'mes_fatura': '2026-11'},
  ];
  final envelopes = <Map<String, dynamic>>[
    for (final (id, v) in const [
      ('mercado', 1200), ('combustivel', 450), ('lazer', 350), ('farmacia', 120),
      ('vestuario', 130), ('pets', 100), ('celular', 80), ('casa', 60),
    ])
      {'id': id, 'valor_planejado': v},
  ];
  const comprasOut = <CompraMes>[
    (valor: 40, envelopeId: 'mercado', forma: 'credito'),
    (valor: 16, envelopeId: 'combustivel', forma: 'credito'),
  ];

  LimiteMes outubro({
    List<Map<String, dynamic>>? rec,
    List<CompraMes> compras = comprasOut,
    List<Map<String, dynamic>>? comp,
  }) =>
      LimiteMes(
        mes: '2026-10',
        receitas: rec ?? receitas,
        contasDoMes: contasOut,
        compromissos: comp ?? compromissos,
        envelopes: envelopes,
        compras: compras,
      );

  test('limite e disponível de outubro', () {
    final l = outubro();
    expect(l.provisaoContas, closeTo(4050.50, 0.001));
    expect(l.lancamentosFuturos, closeTo(2142.50, 0.001));
    expect(l.limite, closeTo(-993, 0.001));
    expect(l.disponivel, closeTo(-1049, 0.001));
    expect(l.faturaEmFormacao, closeTo(2198.50, 0.001));
    expect(l.totalOrcado, 2490);
    expect(l.saldoADistribuir, closeTo(-3483, 0.001));
  });

  test('receita eventual entra no caixa do mês, não no limite do salário', () {
    final aluguel = {'nome': 'Aluguel da casa', 'valor': 1000.0, 'tipo': 'eventual', 'recebido': true, 'destino': 'mes'};
    final noMes = outubro(rec: [...receitas.take(2), aluguel]);
    expect(noMes.limite, closeTo(-993, 0.001));
    expect(noMes.caixa.dinheiroDoMes, 1000);
    final l = outubro(rec: [...receitas.take(2), {...aluguel, 'destino': 'reserva'}]);
    expect(l.limite, closeTo(-993, 0.001));
    expect(l.caixa.dinheiroDoMes, 0);
    expect(l.guardadoNaReserva, 1000);
  });

  group('mês com fatura paga em parte', () {
    // Contas do mês, com a fatura paga em parte.
    final contasCheias = <Map<String, dynamic>>[
      {'nome': 'Fatura Azul', 'valor': 6000.50, 'valor_pago': 4500.25, 'recorrente': false},
      for (final (n, v) in const [
        ('Aluguel apartamento', 1800.00), ('Curso', 450.00), ('Água', 40.00), ('Plano de saúde', 700.00),
        ('Cartão Bia', 300.00), ('Contador', 150.00), ('Internet', 110.50), ('Energia (estimativa)', 350.00),
        ('Gás (estimativa)', 60.00), ('Condomínio (estimativa)', 500.00),
      ])
        {'nome': n, 'valor': v, 'recorrente': true, 'pago': false},
    ];
    LimiteMes real({List<Map<String, dynamic>>? rec, List<Map<String, dynamic>>? contas, List<CompraMes> compras = comprasOut}) =>
        LimiteMes(
          mes: '2026-10',
          receitas: rec ?? receitas,
          contasDoMes: contas ?? contasCheias,
          compromissos: compromissos,
          envelopes: envelopes,
          compras: compras,
          dinheiroAnterior: 4500.25,
        );

    test('card e orçamento', () {
      final l = real();
      expect(l.provisaoContas, closeTo(4460.50, 0.001));
      expect(l.limite, closeTo(-1403, 0.001)); // disponível para planejar
      expect(l.resultadoPrevisto, closeTo(-3893, 0.001));
      expect(l.podeGastar, closeTo(2434, 0.001));
      expect(l.selo, SeloMes.dependeDaReserva);
    });

    test('contas de outubro: fatura cheia com pagamento parcial', () {
      final l = real();
      expect(l.caixa.totalContas, closeTo(10461, 0.001));
      expect(l.caixa.totalPago, closeTo(4500.25, 0.001));
      expect(l.caixa.faltaPagar, closeTo(5960.75, 0.001));
      expect(l.caixa.cobertoPelaReserva, 0);
      expect(l.caixa.faltaNoMes, closeTo(5960.75, 0.001));
      expect(l.saiDaReservaAteOSalario, closeTo(5960.75 + 3893, 0.001));
    });

    test('a fatura em duas linhas dá o mesmo total', () {
      final dividida = [
        {'nome': 'Fatura Azul – parte paga', 'valor': 4500.25, 'pago': true},
        {'nome': 'Fatura Azul – restante', 'valor': 1500.25, 'pago': false},
        ...contasCheias.skip(1),
      ];
      final l = real(contas: dividida);
      expect(l.caixa.totalContas, closeTo(10461, 0.001));
      expect(l.caixa.totalPago, closeTo(4500.25, 0.001));
    });

    test('pagar o aluguel do apartamento: sai da reserva o que passou do salário', () {
      final contas = [
        for (final c in contasCheias) c['nome'] == 'Aluguel apartamento' ? {...c, 'pago': true} : c,
      ];
      final l = real(contas: contas);
      expect(l.caixa.cobertoPelaReserva, closeTo(1800, 0.001));
      expect(l.saiDaReservaAteOSalario - l.caixa.cobertoPelaReserva, closeTo(5960.75 + 3893 - 1800, 0.001));
    });

    test('aluguel da casa recebido reduz o que sai da reserva', () {
      final aluguel = {'nome': 'Aluguel da casa', 'valor': 1000.0, 'tipo': 'eventual', 'recebido': true, 'destino': 'mes'};
      final l = real(rec: [...receitas.take(2), aluguel]);
      expect(l.limite, closeTo(-1403, 0.001));
      expect(l.caixa.faltaNoMes, closeTo(4960.75, 0.001));
    });

    test('receita eventual paga primeiro as contas do mês; só a sobra entra no orçamento', () {
      final aluguel = {'nome': 'Aluguel da casa', 'valor': 1000.0, 'tipo': 'eventual', 'recebido': true, 'destino': 'mes'};
      final l = real(rec: [...receitas.take(2), aluguel]);
      expect(l.caixa.receitasUsadas, 1000); // outubro ainda precisa de 5.960,75
      expect(l.eventuaisNoCiclo, 0);
      expect(l.limite, closeTo(-1403, 0.001));
      // Contas do mês de R$ 5.000: faltam 499,75 além do salário; o resto do aluguel vai para o orçamento
      final s = real(rec: [...receitas.take(2), aluguel], contas: [{'nome': 'Contas', 'valor': 5000.0}]);
      expect(s.caixa.receitasUsadas, closeTo(499.75, 0.001));
      expect(s.eventuaisNoCiclo, closeTo(500.25, 0.001));
      expect(s.limite, closeTo(5200 - 0 - 2142.50 + 500.25, 0.001)); // sem contas recorrentes
      expect(s.caixa.faltaNoMes, 0);
    });

    test('Pix sai do caixa na hora; crédito não', () {
      final l = real(compras: [...comprasOut, (valor: 30, envelopeId: 'lazer', forma: 'pix')]);
      expect(l.caixa.comprasAVista, 30);
      expect(l.caixa.faltaNoMes, closeTo(5990.75, 0.001));
      expect(l.podeGastar, closeTo(2404, 0.001));
    });

    test('selos', () {
      final estourou = real(compras: [(valor: 3000, envelopeId: 'mercado', forma: 'credito')]);
      expect(estourou.selo, SeloMes.acimaDoOrcamento);
      final folgado = LimiteMes(
        mes: '2026-10',
        receitas: [{'valor': 9000.0, 'tipo': 'dinheiro'}],
        contasDoMes: [{'valor': 1000.0, 'recorrente': true, 'pago': true}],
        compromissos: const [],
        envelopes: envelopes,
        compras: comprasOut,
        dinheiroAnterior: 1000,
      );
      expect(folgado.selo, SeloMes.cobertoPeloSalario);
      expect(folgado.resultadoProjetado, closeTo(9000 - 1000 - 2490, 0.001));
    });
  });

  test('pendente de envelope já desconta do disponível; VA separado', () {
    final l = outubro(compras: [
      ...comprasOut,
      (valor: 100, envelopeId: null, forma: 'credito'),
      (valor: 80, envelopeId: 'mercado', forma: 'va'),
    ]);
    expect(l.pendenteDeEnvelope, 100);
    expect(l.disponivel, closeTo(-1149, 0.001));
    expect(l.disponivelVa, 620);
    expect(l.realizadoDe(envelopes.first), 40); // VA não entra no envelope do cartão
  });

  test('compra parcelada 3.000 em 7x', () {
    expect(valorParcela(3000, 7), 428.57);
    final c = compromissoDaParcelada(familiaId: 'f', descricao: 'TV', valorTotal: 3000, parcelas: 7, mes: '2026-10');
    final l = outubro(
      compras: [...comprasOut, (valor: 428.57, envelopeId: 'pets', forma: 'credito')],
      comp: [...compromissos, c],
    );
    expect(l.disponivel, closeTo(-1477.57, 0.001));
    expect(l.disponivelDe(envelopes[5]), closeTo(-328.57, 0.001));
    expect(itemNaFatura(c, '2026-11'), isNull); // a 1ª é compra do mês
    expect(itemNaFatura(c, '2026-12')!.parcela, 2);
    expect(itemNaFatura(c, '2027-05')!.parcela, 7);
    expect(itemNaFatura(c, '2027-06'), isNull);
  });

  test('economia e déficit', () {
    final l = outubro();
    expect(l.economiaEmEnvelopes, closeTo(2490 - 56, 0.001));
    expect(l.resultadoProjetado, closeTo(-3483, 0.001));
    expect(l.faltaNoCiclo, closeTo(3483, 0.001));
  });
}
