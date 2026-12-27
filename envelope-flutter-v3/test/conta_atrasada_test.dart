import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/core/plano/contas_lista.dart';
import 'package:nosso_bolso_v3/screens/planos/widgets/fixos_card.dart';

void main() {
  final hoje = DateTime(2026, 12, 27);
  SituacaoConta s(String? mes, int? dia, {bool pago = false, DateTime? em}) =>
      situacaoDaConta({'mes': mes, 'dia_vencimento': dia, 'pago': pago}, em ?? hoje);

  test('conta de janeiro vista em dezembro está em dia', () {
    for (final dia in [1, 10, 20, 27, 31]) {
      expect(s('2027-01', dia), SituacaoConta.emDia, reason: 'dia $dia');
    }
  });

  test('no próprio mês, vale o dia', () {
    expect(s('2026-12', 10), SituacaoConta.atrasada);
    expect(s('2026-12', 27), SituacaoConta.venceHoje);
    expect(s('2026-12', 28), SituacaoConta.emDia);
  });

  test('mês passado sem pagar está atrasado, mesmo com dia maior', () {
    expect(s('2026-11', 30), SituacaoConta.atrasada);
    expect(s('2026-12', 31, em: DateTime(2027, 1, 2)), SituacaoConta.atrasada);
  });

  test('paga ou sem dia nunca atrasa; dia 31 em fevereiro vale o último', () {
    expect(s('2026-11', 10, pago: true), SituacaoConta.emDia);
    expect(s('2026-11', null), SituacaoConta.emDia);
    expect(s('2027-02', 31, em: DateTime(2027, 2, 28)), SituacaoConta.venceHoje);
    expect(s(null, 10), SituacaoConta.atrasada);
  });

  testWidgets('o cartão só mostra ATRASADO quando passou da data', (t) async {
    final n = DateTime.now();
    String mes(int soma) {
      final d = DateTime(n.year, n.month + soma);
      return '${d.year}-${d.month.toString().padLeft(2, '0')}';
    }

    Future<void> mostrar(String m) => t.pumpWidget(MaterialApp(
        home: Scaffold(
            body: FixosCard(
                fixo: {'nome': 'Conta teste', 'valor': 50.0, 'pago': false, 'mes': m, 'dia_vencimento': 1},
                selecionado: false,
                modoSelecao: false,
                onTogglePago: (_) {},
                onTap: () {},
                onLongPress: () {},
                onEditar: () {},
                onExcluir: () {}))));

    await mostrar(mes(1));
    expect(find.text('ATRASADO'), findsNothing);
    await mostrar(mes(-1));
    expect(find.text('ATRASADO'), findsOneWidget);
  });
}
