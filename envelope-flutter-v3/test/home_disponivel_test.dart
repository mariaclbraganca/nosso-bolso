import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/core/plano/cartoes.dart';
import 'package:nosso_bolso_v3/core/providers/cartoes_provider.dart';
import 'package:nosso_bolso_v3/core/plano/plano_mes.dart';
import 'package:nosso_bolso_v3/screens/home/widgets/home_cartao_saldo.dart';
import 'package:nosso_bolso_v3/ui/theme/nb_theme.dart';

void main() {
  test('último dia útil', () {
    expect(ultimoDiaUtil('2026-10'), '30/10'); // 31/10/2026 é sábado
    expect(ultimoDiaUtil('2026-11'), '30/11');
    expect(ultimoDiaUtil('2027-01'), '29/01'); // 31 domingo, 30 sábado
  });

  testWidgets('Card do Início com os números de outubro', (t) async {
    final l = LimiteMes(
      mes: '2026-10',
      receitas: const [
        {'tipo': 'dinheiro', 'valor': 5200.0},
        {'tipo': 'vale', 'valor': 700.0},
        {'nome': 'Aluguel da casa', 'tipo': 'eventual', 'valor': 1000.0, 'recebido': false},
      ],
      contasDoMes: const [
        {'nome': 'Fatura Azul', 'valor': 6000.50, 'valor_pago': 4500.25},
        {'nome': 'Recorrentes', 'valor': 4460.50, 'recorrente': true},
      ],
      compromissos: const [
        {'descricao': 'Parcelas e assinaturas', 'valor': 2142.50, 'mes_fatura': '2026-11'},
      ],
      envelopes: const [
        {'id': 'mercado', 'valor_planejado': 2490},
      ],
      compras: const [
        (valor: 56, envelopeId: 'mercado', forma: 'credito'),
        (valor: 30, envelopeId: 'va', forma: 'va'),
      ],
      dinheiroAnterior: 4500.25,
    );
    await t.pumpWidget(ProviderScope(
      overrides: [
        cartoesProvider.overrideWith((ref) async => const [Cartao.padrao]),
        faturaDoCartaoProvider.overrideWith((ref, a) => 2198.50),
      ],
      child: MaterialApp(
        theme: nossoBolsoTheme(),
        home: Scaffold(body: SingleChildScrollView(child: CartaoDisponivel(limite: l))),
      ),
    ));
    await t.pump();
    expect(t.takeException(), isNull);
    expect(find.text('PODE GASTAR AINDA EM OUTUBRO'), findsOneWidget);
    expect(find.text(brl(2434)), findsOneWidget);
    expect(find.text('Vai sair da reserva: ${brl(5960.75)}'), findsOneWidget);
    expect(find.text('para terminar de pagar as contas de outubro · se aluguel da casa cair: ${brl(4960.75)}'), findsOneWidget);
    expect(find.textContaining('novembro'), findsNothing); // o Início fala só de outubro
    // contas ficam na aba Contas; o VA, no envelope dele (sem repetir no Início)
    expect(find.text('CONTAS QUE VENCEM EM OUTUBRO'), findsNothing);
    expect(find.text('Vale-alimentação'), findsNothing);
    expect(find.text('FATURAS DOS CARTÕES'), findsOneWidget);
    expect(find.text(brl(2198.50)), findsOneWidget); // 2.142,50 + 56 no crédito
  });

  testWidgets('Mês que passou do orçado fica negativo e explica o motivo', (t) async {
    final l = LimiteMes(
      mes: '2026-10',
      receitas: const [{'tipo': 'dinheiro', 'valor': 9000.0}],
      contasDoMes: const [],
      compromissos: const [],
      envelopes: const [
        {'id': 'm', 'valor_planejado': 1000},
        {'id': 's', 'valor_planejado': 0},
      ],
      compras: const [
        (valor: 1010, envelopeId: 'm', forma: 'pix'),
        (valor: 2400, envelopeId: 's', forma: 'pix'),
      ],
    );
    expect(l.selo, SeloMes.acimaDoOrcamento);
    await t.pumpWidget(ProviderScope(
      overrides: [
        cartoesProvider.overrideWith((ref) async => const [Cartao.padrao]),
        faturaDoCartaoProvider.overrideWith((ref, a) => 0),
      ],
      child: MaterialApp(
        theme: nossoBolsoTheme(),
        home: Scaffold(body: SingleChildScrollView(child: CartaoDisponivel(limite: l))),
      ),
    ));
    await t.pump();
    expect(find.text(brl(-2410)), findsOneWidget);
    expect(find.text('Acima do orçamento de ${brl(1000)} · já gastou ${brl(3410)}'), findsOneWidget);
    expect(find.text('${brl(2400)} foram em categorias sem orçado'), findsOneWidget);
  });
}
