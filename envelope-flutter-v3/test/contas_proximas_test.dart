import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/core/plano/contas_proximas.dart';
import 'package:nosso_bolso_v3/core/plano/falas.dart';
import 'package:nosso_bolso_v3/core/plano/plano_mes.dart';

Map<String, dynamic> conta(String nome, String mes, int dia, {bool pago = false, double? parte}) =>
    {'nome': nome, 'mes': mes, 'dia_vencimento': dia, 'valor': 100.0, 'pago': pago, if (parte != null) 'valor_pago': parte};

void main() {
  final hoje = DateTime(2026, 12, 30, 15);

  test('No fim do mês avisa a conta do começo do mês seguinte', () {
    final l = contasProximas([
      conta('Luz', '2027-01', 1),
      conta('Aluguel', '2027-01', 6),
      conta('Longe', '2027-01', 7),
      conta('Hoje', '2026-12', 30),
      conta('Já passou', '2026-12', 5),
      conta('Paga', '2027-01', 2, pago: true),
      conta('Quitada em partes', '2027-01', 2, parte: 100),
    ], hoje);
    expect([for (final c in l) c.conta['nome']], ['Hoje', 'Luz', 'Aluguel']);
  });

  test('Só o que falta pagar; dia 31 em mês curto é o último dia', () {
    final l = contasProximas([conta('Parte', '2027-02', 31, parte: 30)], DateTime(2027, 2, 25));
    expect((l.single.falta, l.single.vence), (70.0, DateTime(2027, 2, 28)));
  });

  test('A fala do Início diz o dia certo do mês seguinte', () {
    final c = [conta('Luz', '2027-01', 1), conta('Aluguel', '2027-01', 6)];
    final l = LimiteMes(mes: '2026-12', receitas: const [], contasDoMes: const [], compromissos: const [], envelopes: const [], compras: const []);
    expect(falaDoInicio(l: l, contas: c, pendentes: 0, hoje: hoje)!.texto, startsWith('Luz vence na sexta (01/01)'));
    expect(quandoVence(DateTime(2026, 12, 31), DateTime(2027, 1, 1)), 'amanhã (01/01)');
  });
}
