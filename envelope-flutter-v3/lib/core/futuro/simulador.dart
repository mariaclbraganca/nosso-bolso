/// O motor das simulações: um só para qualquer objetivo. Cruza os custos com
/// os próximos meses da família e diz se cabe, o que falta e o que resolve.
/// Conta de app, nunca de IA.
library;

import 'dart:math';
import '../plano/plano_mensal.dart' show semAcento;
import 'acoes_futuro.dart';
import 'custos.dart';
import 'diagnostico.dart';
import 'futuro_base.dart';
import 'simulacao.dart';

export 'diagnostico.dart';

class Simulador {
  Simulador(this.base, this.cenario) : acoes = acoesPossiveis(base);
  final FuturoBase base;
  final CenarioFuturo cenario;
  final List<AcaoFuturo> acoes;

  int quando(Simulacao s) => base.indice(s.quando);
  List<AcaoFuturo> ligadas(Simulacao s) => [for (final a in acoes) if (s.acoes.contains(a.chave)) a];

  /// Sobra do mês com as ações ligadas, antes da simulação.
  double livre(Simulacao s, int k) =>
      base.resultado(k, cenario) + ligadas(s).fold(0.0, (t, a) => t + a.porMes) + s.rendaExtra;
  double _livreCom13(Simulacao s, int k) =>
      livre(s, k) + (base.mes(k).endsWith('-12') ? ligadas(s).fold(0.0, (t, a) => t + a.porAno) : 0);

  /// Sobra do mês com tudo: ações e simulação.
  double depois(Simulacao s, int k) => livre(s, k) - fluxo(s, k).porMes;

  double valorContasQueSaem(Simulacao s) {
    final nomes = {for (final n in s.contasQueSaem) semAcento(n)};
    return somaLinhas(base.contasFixas.where((c) => nomes.contains(semAcento(c.nome))));
  }

  int inicioDo(Simulacao s, CustoSimulado c) => max(0, quando(s) - (c.por.todoMes ? 0 : c.mesesAntes));

  /// Dinheiro que sai no mês [k]: de uma vez e o que pesa todo mês.
  ({double umaVez, double porMes}) fluxo(Simulacao s, int k) {
    var uma = 0.0, mes = 0.0;
    for (final c in s.custos) {
      final a = inicioDo(s, c);
      if (k < a) continue;
      if (c.por.todoMes) {
        if (c.duracao == 0 || k < a + c.duracao) mes += valorDoCusto(s, c);
        continue;
      }
      final e = emprestimo(s, c);
      if (k == a) uma += e.entrada;
      if (e.parcela > 0 && k < a + c.parcelas) mes += e.parcela;
    }
    if (k >= quando(s)) mes -= valorContasQueSaem(s) + s.mudancaRenda;
    return (umaVez: uma, porMes: mes);
  }

  ContaSimulacao conta(Simulacao s) {
    var total = 0.0, hora = 0.0, parcela = 0.0, juros = 0.0, novo = 0.0;
    for (final c in s.custos) {
      final v = valorDoCusto(s, c);
      if (c.por.todoMes) {
        novo += v;
        continue;
      }
      final e = emprestimo(s, c);
      total += v;
      hora += e.entrada;
      parcela += e.parcela;
      juros += e.juros;
    }
    return (
      total: total, naHora: hora, parcela: parcela, juros: juros, mensalNovo: novo,
      contasQueSaem: valorContasQueSaem(s), mes: fluxo(s, quando(s)).porMes,
    );
  }

  Diagnostico diagnostico(Simulacao s) {
    var caixa = s.jaTem, falta = 0.0, extra = 0.0, sobra = 0.0, pago = 0.0, doObjetivo = 0.0;
    double? pior;
    int? quem;
    final fim = quando(s) + 12;
    for (var k = 0; k <= fim; k++) {
      final f = fluxo(s, k);
      caixa -= f.umaVez;
      pago += f.umaVez;
      if (f.umaVez > 0.004) {
        if (-caixa > falta) {
          falta = -caixa;
          quem = k;
          doObjetivo = pago - s.jaTem;
        }
        if (caixa < 0) extra = max(extra, -caixa / max(1, k));
        sobra = caixa;
      }
      if (f.porMes > 0.004) pior = min(pior ?? double.infinity, livre(s, k) - f.porMes);
      caixa += _livreCom13(s, k) - f.porMes;
    }
    if (pior != null && pior < -0.01) extra = max(extra, -pior);
    return Diagnostico(
        falta: falta, mesDaFalta: quem, pior: pior, sobra: sobra, extra: extra, doObjetivo: max(0, doObjetivo));
  }

  /// Quanto guardar por mês para pagar tudo no dia, sem depender da sobra.
  /// Manda o vencimento mais apertado, que pode vir antes da data do objetivo.
  ({double valor, int ate}) guardarPorMes(Simulacao s) {
    var pago = 0.0, valor = 0.0, ate = quando(s);
    for (var k = 0; k <= quando(s); k++) {
      final v = fluxo(s, k).umaVez;
      pago += v;
      if (v > 0.004 && (pago - s.jaTem) / max(1, k) > valor) {
        valor = (pago - s.jaTem) / max(1, k);
        ate = k;
      }
    }
    return (valor: valor, ate: ate);
  }

  Simulacao comTodas(Simulacao s) => s.copyWith(acoes: [for (final a in acoes) a.chave]);

  Veredito veredito(Simulacao s) {
    if (s.vazia || (s.mudancaRenda == 0 && s.contasQueSaem.isEmpty && s.custos.every((c) => valorDoCusto(s, c) < 0.005))) {
      return Veredito.faltaOrcar;
    }
    if (diagnostico(s).ok) return conta(s).mes < -0.004 ? Veredito.melhora : Veredito.cabe;
    return diagnostico(comTodas(s)).ok ? Veredito.comAjustes : Veredito.naoCabe;
  }

  /// Primeira data em que cabe com as ações ligadas (até 10 anos).
  String? primeiraData(Simulacao s) {
    for (var d = 1; d <= 120; d++) {
      if (diagnostico(s.copyWith(quando: base.mes(d))).ok) return base.mes(d);
    }
    return null;
  }

  /// Menos ações possíveis para caber; se nem todas bastam, todas.
  Simulacao maisLeve(Simulacao s) {
    var x = s.copyWith(acoes: const []);
    for (final a in acoes) {
      if (diagnostico(x).ok) break;
      x = x.copyWith(acoes: [...x.acoes, a.chave]);
    }
    if (!diagnostico(x).ok) return x;
    for (final k in x.acoes.reversed.toList()) {
      final y = x.copyWith(acoes: [for (final z in x.acoes) if (z != k) z]);
      if (diagnostico(y).ok) x = y;
    }
    return x;
  }

  /// Quanto do caminho já andou, de 0 a 100, em relação a não fazer nada
  /// (null = já cabia sem ação nenhuma).
  int? andou(Simulacao s) {
    final inicio = diagnostico(s.copyWith(acoes: const [], rendaExtra: 0)).extra;
    if (inicio <= 1) return null;
    final d = diagnostico(s);
    return ((1 - d.extra / inicio) * 100).round().clamp(0, d.ok ? 100 : 99);
  }

  CustoSimulado? maiorCusto(Simulacao s) {
    final l = [for (final c in s.custos) if (!c.por.todoMes && valorDoCusto(s, c) > 0) c]
      ..sort((a, b) => valorDoCusto(s, b).compareTo(valorDoCusto(s, a)));
    return l.firstOrNull;
  }
}
