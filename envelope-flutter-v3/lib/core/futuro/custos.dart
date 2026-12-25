/// Quanto vale cada custo de uma simulação e como explicar a conta.
library;

import 'dart:math';
import '../../ui/theme/nb_theme.dart' show brl;
import 'simulacao.dart';

String plural(int n, String um, String varios) => '$n ${n == 1 ? um : varios}';
String numeroBr(double v) => (v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toString()).replaceAll('.', ',');

int noites(Simulacao s) => max(1, s.dias - 1);

/// Valor do custo já contado (o mensal e o anual, por mês).
double valorDoCusto(Simulacao s, CustoSimulado c) => switch (c.por) {
      PorCusto.total || PorCusto.mes => c.valor,
      PorCusto.pessoa => c.valor * s.pessoas,
      PorCusto.dia => c.valor * s.dias,
      PorCusto.noite => c.valor * noites(s),
      PorCusto.pessoaDia => c.valor * s.pessoas * s.dias,
      PorCusto.ano => c.valor / 12,
      PorCusto.km => c.kmPorLitro > 0 ? c.km / c.kmPorLitro * c.valor : 0,
      PorCusto.maior => c.valor / 100 *
          s.custos.where((x) => !x.por.todoMes && !x.por.percentual).fold(0.0, (m, x) => max(m, valorDoCusto(s, x))),
      PorCusto.folga => c.valor / 100 *
          s.custos.where((x) => !x.por.todoMes && x.por != PorCusto.folga).fold(0.0, (t, x) => t + valorDoCusto(s, x)),
    };

/// "3 pessoas × R$ 450,00" (vazio quando não há conta para explicar).
String comoCalculou(Simulacao s, CustoSimulado c) {
  final p = plural(s.pessoas, 'pessoa', 'pessoas'), d = plural(s.dias, 'dia', 'dias'), v = brl(c.valor);
  return switch (c.por) {
    PorCusto.total => '',
    PorCusto.pessoa => '$p × $v',
    PorCusto.dia => '$d × $v',
    PorCusto.noite => '${plural(noites(s), 'noite', 'noites')} × $v',
    PorCusto.pessoaDia => '$p × $d × $v',
    PorCusto.km => '${c.km} km, ${numeroBr(c.kmPorLitro)} km por litro, $v o litro',
    PorCusto.ano => '$v por ano, separado por mês',
    PorCusto.mes => c.duracao > 0 ? 'Por ${plural(c.duracao, 'mês', 'meses')}' : 'Todo mês, sem data para acabar',
    PorCusto.maior => '${numeroBr(c.valor)}% do maior custo',
    PorCusto.folga => '${numeroBr(c.valor)}% dos outros custos',
  };
}

/// O que é pago na hora, a parcela (no financiado, a primeira) e os juros.
({double entrada, double parcela, double juros}) emprestimo(Simulacao s, CustoSimulado c) {
  final v = valorDoCusto(s, c);
  if (c.por.todoMes || c.pagamento == Pagamento.vista || v <= 0) return (entrada: v, parcela: 0, juros: 0);
  final entrada = min(c.entrada, v), falta = v - entrada, j = c.jurosMes / 100, n = max(1, c.parcelas);
  if (c.pagamento == Pagamento.financiado) {
    return (entrada: entrada, parcela: falta / n + falta * j, juros: falta * j * (n + 1) / 2);
  }
  final parcela = j > 0 ? falta * j / (1 - pow(1 + j, -n)) : falta / n;
  return (entrada: entrada, parcela: parcela, juros: parcela * n - falta);
}

/// O que está errado no custo que a pessoa preencheu (null = pode salvar).
String? erroDoCusto(Simulacao comEle, CustoSimulado c) {
  if (c.nome.isEmpty) return 'Diga o que é.';
  if (c.por == PorCusto.km && (c.km <= 0 || c.kmPorLitro <= 0 || c.valor <= 0)) {
    return 'Informe a distância, os km por litro e o preço do litro.';
  }
  if (c.valor <= 0) return 'Informe o valor ou toque em "Ainda não sei o valor".';
  if (c.por.todoMes || c.pagamento == Pagamento.vista) return null;
  if (c.parcelas < 1 || c.parcelas > 420) return 'Informe de 1 a 420 parcelas.';
  if (c.entrada > valorDoCusto(comEle, c)) return 'A entrada passa do valor.';
  if (c.jurosMes > 15) return 'Confira os juros: é a taxa por mês.';
  return null;
}
