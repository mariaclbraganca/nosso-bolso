import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/core/plano/plano_mes.dart';

void main() {
  // Fatura que vence em 11/2026 tem a parcela 2/3 da Oficina e a 6/12 do Fone…
  final compromissos = <Map<String, dynamic>>[
    {'descricao': 'Oficina', 'valor': 450.10, 'mes_fatura': '2026-11', 'parcela_atual': 2, 'total_parcelas': 3},
    {'descricao': 'Fone', 'valor': 60.50, 'mes_fatura': '2026-11', 'parcela_atual': 2, 'total_parcelas': 12},
    {'descricao': 'Aplicativo', 'valor': 100.10, 'mes_fatura': '2026-11', 'parcela_atual': null, 'total_parcelas': null},
  ];

  test('meses', () {
    expect(somarMeses('2026-11', 2), '2027-01');
    expect(somarMeses('2026-01', -1), '2025-12');
    expect(mesesEntre('2026-11', '2027-02'), 3);
  });

  test('o que cai em cada fatura', () {
    expect(comprometidoNaFatura(compromissos, '2026-10'), 0); // antes de começar
    expect(comprometidoNaFatura(compromissos, '2026-11'), closeTo(610.70, 0.001));
    expect(comprometidoNaFatura(compromissos, '2026-12'), closeTo(610.70, 0.001)); // 3/3
    expect(comprometidoNaFatura(compromissos, '2027-01'), closeTo(160.60, 0.001)); // Oficina acabou
    final dez = itensDaFatura(compromissos, '2026-12');
    expect(dez.first.parcela, 3);
    expect(dez.last.parcela, isNull);
  });
}
