import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/core/plano/pendentes_fatura.dart';
import 'package:nosso_bolso_v3/core/providers/plano_provider.dart';

void main() {
  final transacoes = <Map<String, dynamic>>[
    {'id': 't1', 'tipo': 'despesa', 'valor': 20.0, 'data': '2026-12-02', 'envelope_id': 'mercado'},
    {'id': 't2', 'tipo': 'despesa', 'valor': 4.30, 'data': '2026-12-03', 'envelope_id': 'alanna'},
  ];

  group('pendentesSemLancamento', () {
    test('captura com despesa de mesmo valor em até 1 dia sai da conta', () {
      final resto = pendentesSemLancamento([
        {'valor_total': 20.0, 'data_compra': '2026-12-01T10:00:00'},
      ], transacoes);
      expect(resto, isEmpty);
    });

    test('duas capturas iguais casam com uma despesa só', () {
      final resto = pendentesSemLancamento([
        {'valor_total': 20.0, 'data_compra': '2026-12-02T10:00:00'},
        {'valor_total': 20.0, 'data_compra': '2026-12-02T18:00:00'},
      ], transacoes);
      expect(resto, hasLength(1));
    });

    test('valor diferente ou mais de 1 dia de distância continua pendente', () {
      final resto = pendentesSemLancamento([
        {'valor_total': 11.98, 'data_compra': '2026-12-02T10:00:00'},
        {'valor_total': 20.0, 'data_compra': '2026-11-28T10:00:00'},
      ], transacoes);
      expect(resto, hasLength(2));
    });
  });

  test('envelope de outro cartão não entra no crédito do Nubank, mas conta no mês', () {
    expect(ehEnvelopeOutroCartao({'nome_envelope': 'Cartão Alanna'}), isTrue);
    expect(ehEnvelopeOutroCartao({'nome_envelope': 'Mercado'}), isFalse);
    final compras = comprasDoMes(transacoes, const [], const {}, idsOutroCartao: {'alanna'});
    expect(compras.map((c) => c.forma), ['credito', 'outro_cartao']);
  });

  test('captura do iFood Benefícios é VA, não crédito', () {
    expect(formaDaCaptura({'fonte': 'ifood'}), 'va');
    expect(formaDaCaptura({'tipo_notificacao': 'pix_enviado'}), 'pix');
    expect(formaDaCaptura({'tipo_notificacao': 'compra'}), 'credito');
  });
}
