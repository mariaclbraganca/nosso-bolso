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
        {'tipo': 'dinheiro', 'valor': 5491.0},
        {'tipo': 'vale', 'valor': 750.0},
        {'nome': 'Aluguel da casa', 'tipo': 'eventual', 'valor': 1150.0, 'recebido': false},
      ],
      contasDoMes: const [
        {'nome': 'Fatura Aruã', 'valor': 7058.46, 'valor_pago': 5370.38},
        {'nome': 'Recorrentes', 'valor': 5173.25, 'recorrente': true},
      ],
      compromissos: const [
        {'descricao': 'Parcelas e assinaturas', 'valor': 2339.99, 'mes_fatura': '2026-11'},
      ],
      envelopes: const [
        {'id': 'mercado', 'valor_planejado': 2722},
      ],
      compras: const [
        (valor: 56, envelopeId: 'mercado', forma: 'credito'),
        (valor: 30, envelopeId: 'va', forma: 'va'),
      ],
      dinheiroAnterior: 5370.38,
    );
    await t.pumpWidget(ProviderScope(
      overrides: [
        cartoesProvider.overrideWith((ref) async => const [Cartao.padrao]),
        faturaDoCartaoProvider.overrideWith((ref, a) => 2395.99),
      ],
      child: MaterialApp(
        theme: nossoBolsoTheme(),
        home: Scaffold(body: SingleChildScrollView(child: CartaoDisponivel(limite: l))),
      ),
    ));
    await t.pump();
    expect(t.takeException(), isNull);
    expect(find.text('PODE GASTAR AINDA EM OUTUBRO'), findsOneWidget);
    expect(find.text(brl(2666)), findsOneWidget);
    expect(find.text('Vai sair da reserva: ${brl(6861.33)}'), findsOneWidget);
    expect(find.text('para terminar de pagar as contas de outubro · se aluguel da casa cair: ${brl(5711.33)}'), findsOneWidget);
    expect(find.textContaining('novembro'), findsNothing); // o Início fala só de outubro
    // contas ficam na aba Contas; o VA, no envelope dele (sem repetir no Início)
    expect(find.text('CONTAS QUE VENCEM EM OUTUBRO'), findsNothing);
    expect(find.text('Vale-alimentação'), findsNothing);
    expect(find.text('FATURAS DOS CARTÕES'), findsOneWidget);
    expect(find.text(brl(2395.99)), findsOneWidget); // 2.339,99 + 56 no crédito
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
