import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/core/plano/sugestao_orcamento.dart';

void main() {
  final envs = [
    {'id': 'lazer', 'nome_envelope': 'Lazer', 'valor_planejado': 200},
    {'id': 'pets', 'nome_envelope': 'Pets', 'valor_planejado': 100},
  ];
  final trans = [
    {'tipo': 'despesa', 'envelope_id': 'lazer', 'data': '2026-10-05', 'valor': 250},
    {'tipo': 'despesa', 'envelope_id': 'lazer', 'data': '2026-11-05', 'valor': 180},
    {'tipo': 'despesa', 'envelope_id': 'lazer', 'data': '2026-12-05', 'valor': 351},
    {'tipo': 'despesa', 'envelope_id': 'lazer', 'data': '2026-12-06', 'valor': 999, 'deleted_at': 'x'},
    {'tipo': 'despesa', 'envelope_id': 'lazer', 'data': '2027-01-03', 'valor': 40},
    {'tipo': 'receita', 'envelope_id': null, 'data': '2026-12-01', 'valor': 5000},
  ];

  test('Resumo usa os 3 meses antes do planejado e ignora apagadas', () {
    final r = resumirCategorias(envelopes: envs, transacoes: trans, mes: '2027-01');
    expect(r[0].meses, [250, 180, 351]);
    expect(r[0].media, closeTo(260.33, 0.01));
    expect(r[0].vezesPassou, 2);
    expect(r[0].gastoMesAtual, 40);
    expect(r[1].media, 0);
  });

  test('Sem IA: média arredondada para cima; sem gasto mantém o orçado', () {
    final s = sugestaoSemIa(resumirCategorias(envelopes: envs, transacoes: trans, mes: '2027-01'));
    expect(s[0].valor, 270);
    expect(s[1].valor, 100);
  });

  test('Resposta da IA é conferida: id desconhecido e valor negativo saem', () {
    final r = resumirCategorias(envelopes: envs, transacoes: trans, mes: '2027-01');
    final s = validarSugestaoIa(r, [
      {'id': 'lazer', 'valor': 301, 'motivo': 'Passou em 2 de 3 meses.'},
      {'id': 'pets', 'valor': -5},
      {'id': 'inventada', 'valor': 900},
    ]);
    expect(s.map((x) => x.id), ['lazer', 'pets']);
    expect(s[0].valor, 310);
    expect(s[0].motivo, 'Passou em 2 de 3 meses.');
    expect(s[1].valor, 100); // caiu no plano B
    expect(validarSugestaoIa(r, 'lixo').length, 2);
  });

  test('Aviso quando a soma passa do disponível', () {
    final s = <SugestaoCategoria>[(id: 'a', valor: 600, motivo: ''), (id: 'b', valor: 500, motivo: '')];
    expect(avisoDoTotal(s, 1200), isNull);
    expect(avisoDoTotal(s, 1000), contains('R\$ 100,00'));
  });
}
