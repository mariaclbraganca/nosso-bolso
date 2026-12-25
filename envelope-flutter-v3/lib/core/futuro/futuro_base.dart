/// Os próximos meses da família: renda certa menos contas, parcelas e
/// categorias, no mês em que o dinheiro sai. Mesma conta do Planejar.
library;

import '../plano/falas.dart' show nomeDoMes;
import '../plano/fatura_cartao.dart';
import '../plano/plano_mensal.dart' show semAcento;

/// Quantos meses a tela mostra.
const mesesNaTela = 10;

enum CenarioFuturo { orcado, media }

typedef LinhaFuturo = ({String nome, double valor, String? detalhe});

double somaLinhas(Iterable<LinhaFuturo> l) => l.fold(0.0, (s, x) => s + x.valor);

/// Uma categoria do orçado, com o que o app sabe do uso dela.
typedef CategoriaFuturo = ({String id, String nome, double valor, int compras3Meses});

class FuturoBase {
  FuturoBase({
    required this.mesInicial,
    required this.receitasDoPrimeiro,
    required this.receitasFixas,
    required this.contasFixas,
    this.contasPorMes = const {},
    required this.compromissos,
    required this.categorias,
    this.soNoPrimeiro = 0,
    required this.media3Meses,
    this.incertas = const [],
    this.decimoTerceiro = 0,
    this.origemDoOrcado = 'orçado de hoje',
    this.periodoDaMedia = 'últimos 3 meses',
  });

  /// Primeiro mês da tela ('yyyy-MM'); os outros são contados a partir dele.
  final String mesInicial;

  /// Renda certa do primeiro mês (inclui o que já caiu) e a que se repete.
  final List<LinhaFuturo> receitasDoPrimeiro;
  final List<LinhaFuturo> receitasFixas;

  /// Contas que se repetem e as que já existem em um mês específico: a do mês
  /// vale no lugar da repetida de mesmo nome.
  final List<LinhaFuturo> contasFixas;
  final Map<String, List<LinhaFuturo>> contasPorMes;
  final List<Map<String, dynamic>> compromissos;
  final List<CategoriaFuturo> categorias;

  /// Categorias temporárias: só pesam no primeiro mês.
  final double soNoPrimeiro;
  final double media3Meses;

  /// Renda que só conta quando cair.
  final List<LinhaFuturo> incertas;
  final double decimoTerceiro;

  /// De onde saiu o orçado ("orçado de dezembro") e os meses da média.
  final String origemDoOrcado;
  final String periodoDaMedia;

  String mes(int k) => somarMeses(mesInicial, k);

  /// Quantos meses [m] está depois do primeiro (nunca negativo).
  int indice(String m) => mesesEntre(mesInicial, m).clamp(0, 600);

  /// "março" ou, em outro ano, "março de 2028".
  String nome(int k) => nomeDoMesNoFuturo(mes(k), mesInicial);
  String nomeInicio(int k) => '${nome(k)[0].toUpperCase()}${nome(k).substring(1)}';

  List<LinhaFuturo> receitas(int k) => k == 0 ? receitasDoPrimeiro : receitasFixas;

  List<LinhaFuturo> contas(int k) {
    final doMes = contasPorMes[mes(k)] ?? const <LinhaFuturo>[];
    if (doMes.isEmpty) return contasFixas;
    final nomes = {for (final c in doMes) semAcento(c.nome)};
    return [for (final c in contasFixas) if (!nomes.contains(semAcento(c.nome))) c, ...doMes];
  }

  List<LinhaFuturo> itensDoCartao(int k) => [
        for (final i in itensDaFatura(compromissos, mes(k)))
          (nome: i.descricao, valor: i.valor, detalhe: i.parcela == null ? null : 'Parcela ${i.parcela} de ${i.total}'),
      ];

  double parcelas(int k) => comprometidoNaFatura(compromissos, mes(k));
  double get orcado => categorias.fold(0.0, (s, c) => s + c.valor);
  double gastoCategorias(CenarioFuturo c, [int k = 1]) =>
      (c == CenarioFuturo.orcado ? orcado : media3Meses) + (k == 0 && c == CenarioFuturo.orcado ? soNoPrimeiro : 0);

  /// Quanto as parcelas aliviam em relação ao mês anterior (negativo = pesam mais).
  double alivio(int k) => k == 0 ? 0 : parcelas(k - 1) - parcelas(k);

  final _guardado = <(int, CenarioFuturo), double>{};

  /// O que sobra (positivo) ou falta (negativo) no mês.
  double resultado(int k, CenarioFuturo c) => _guardado.putIfAbsent(
      (k, c), () => somaLinhas(receitas(k)) - somaLinhas(contas(k)) - parcelas(k) - gastoCategorias(c, k));

  double get rendaCerta => somaLinhas(receitasFixas);
}

String nomeDoMesNoFuturo(String mes, String referencia) {
  final ano = mes.substring(0, 4);
  return ano == referencia.substring(0, 4) ? nomeDoMes(mes) : '${nomeDoMes(mes)} de $ano';
}

// ── Parcelas e assinaturas ──────────────────────────────────────────────

int? _int(Object? v) => (v as num?)?.toInt();
bool ehAssinatura(Map<String, dynamic> c) => c['total_parcelas'] == null;

/// Mês em que a última parcela é paga (null = assinatura).
String? ultimoMes(Map<String, dynamic> c) => ehAssinatura(c)
    ? null
    : somarMeses(c['mes_fatura'] as String, _int(c['total_parcelas'])! - (_int(c['parcela_atual']) ?? 1));

/// As que ainda pesam de [mesInicial] em diante: parcelas pela que termina
/// primeiro, assinaturas pela mais cara.
({List<Map<String, dynamic>> parcelas, List<Map<String, dynamic>> assinaturas}) compromissosAtivos(
    List<Map<String, dynamic>> todos, String mesInicial) {
  double valor(Map<String, dynamic> c) => ((c['valor'] as num?) ?? 0).toDouble();
  return (
    parcelas: [for (final c in todos) if (!ehAssinatura(c) && ultimoMes(c)!.compareTo(mesInicial) >= 0) c]
      ..sort((a, b) => ultimoMes(a)!.compareTo(ultimoMes(b)!)),
    assinaturas: [for (final c in todos) if (ehAssinatura(c)) c]..sort((a, b) => valor(b).compareTo(valor(a))),
  );
}
