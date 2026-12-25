/// Plano de um mês: o que entra, o que sai e quanto falta ou sobra. Vale o mês
/// em que o dinheiro sai: conta que vence em fevereiro é do plano de fevereiro,
/// e o salário que cai no fim de janeiro paga fevereiro.
library;

import 'contas_lista.dart';
import 'plano_mes.dart' show CaixaDoMes;

double _n(Object? v) => (v as num?)?.toDouble() ?? 0;

/// Como o rascunho começa.
enum BaseRascunho {
  astrix('Sugestão do Astrix'),
  media('Média dos 3 meses'),
  anterior('Orçado do mês anterior'),
  branco('Em branco');

  const BaseRascunho(this.rotulo);
  final String rotulo;
}

/// Uma categoria no plano do mês.
class CategoriaPlano {
  const CategoriaPlano({
    required this.env,
    required this.valor,
    this.gasto = 0,
    this.media = 0,
    this.definido = false,
    this.sugestao,
    this.motivo,
  });
  final Map<String, dynamic> env;
  final double valor;
  final double gasto;
  final double media;

  /// A pessoa escolheu este valor: o rascunho não troca.
  final bool definido;
  final double? sugestao;
  final String? motivo;

  String get id => env['id'] as String;
  String get nome => env['nome_envelope'] as String? ?? 'Categoria';
  String get emoji => env['emoji'] as String? ?? '📦';
  bool get soNesteMes => env['temporaria_mes'] != null;
  double get estimativa => _n(env['estimativa_mes']);

  /// Parte da estimativa sem orçado e que ainda não virou gasto.
  double get semCobertura {
    final falta = estimativa - (gasto > valor ? gasto : valor);
    return falta > 0.004 ? falta : 0;
  }

  bool get noPlano => valor > 0.004 || gasto > 0.004 || semCobertura > 0;
}

/// Fatura de cartão que vence no mês: só informação, porque as compras já
/// saíram das categorias do mês em que foram feitas.
typedef FaturaPlano = ({String nome, int dia, double total, double parcelas, bool paga});

class PlanoMensal {
  PlanoMensal({
    required this.mes,
    required this.rascunho,
    required List<CategoriaPlano> categorias,
    required this.receitas,
    required this.incertas,
    required this.contas,
    required this.faturas,
    required this.parcelas,
    required this.reservas,
    this.pendentes = const [],
    this.semCategoria = 0,
  })  : categorias = [for (final c in categorias) if (c.noPlano) c]..sort((a, b) => _peso(b).compareTo(_peso(a))),
        livres = [for (final c in categorias) if (!c.noPlano) c];

  final String mes;

  /// Mês que ainda vai começar e cujo plano ninguém salvou.
  final bool rascunho;
  final List<CategoriaPlano> categorias;

  /// Categorias que existem mas não estão neste mês (para "Incluir categoria").
  final List<CategoriaPlano> livres;

  /// Certas e as que já caíram: contam no plano.
  final List<Map<String, dynamic>> receitas;

  /// Só contam quando caírem na conta (e o vale-alimentação, que é à parte).
  final List<Map<String, dynamic>> incertas;

  /// Contas do mês com origem, planejado, boleto e quem pagou.
  final List<Map<String, dynamic>> contas;
  final List<FaturaPlano> faturas;
  final double parcelas;
  final List<CategoriaPlano> reservas;

  /// Avisos de boleto esperando resposta (não somam).
  final List<Map<String, dynamic>> pendentes;

  /// Compras capturadas que ainda não têm categoria.
  final double semCategoria;

  static double _peso(CategoriaPlano c) => c.valor > 0 ? c.valor + 1e9 : c.gasto;

  double get entra => receitas.fold(0.0, (s, r) => s + valorDaReceita(r));
  double get totalContas => contas.fold(0.0, (s, c) => s + _n(c['valor']));
  double get pagoContas => contas.fold(0.0, (s, c) => s + CaixaDoMes.pagoDe(c));
  double get totalCategorias => categorias.fold(0.0, (s, c) => s + c.valor);

  /// O que já passou do orçado de cada categoria (sem orçado, passa tudo).
  double get alemDoOrcado =>
      semCategoria + categorias.fold(0.0, (s, c) => s + (c.gasto > c.valor ? c.gasto - c.valor : 0));
  double get semCobertura => categorias.fold(0.0, (s, c) => s + c.semCobertura);
  double get sai => totalContas + parcelas + totalCategorias + alemDoOrcado + semCobertura;

  /// Positivo: ainda pode distribuir. Negativo: falta para fechar o mês.
  double get resultado => entra - sai;

  /// Soma do que conta no plano por pessoa, na ordem em que aparecem.
  Map<String, double> get porPessoa {
    final r = <String, double>{};
    for (final e in receitas) {
      final q = (e['quem'] as String?)?.trim() ?? '';
      if (q.isNotEmpty) r[q] = (r[q] ?? 0) + valorDaReceita(e);
    }
    return r;
  }
}

double valorDaReceita(Map<String, dynamic> r) =>
    r['recebido'] == true ? _n(r['valor_recebido'] ?? r['valor']) : _n(r['valor']);

/// Salário que cai do dia 25 em diante paga o mês seguinte.
bool pagaOMesSeguinte(Map<String, dynamic> r) =>
    (r['tipo'] ?? 'dinheiro') == 'dinheiro' && ((r['dia'] as num?)?.toInt() ?? 0) >= 25;

/// Separa as receitas do plano: as que contam e as que só entram quando caírem.
({List<Map<String, dynamic>> certas, List<Map<String, dynamic>> incertas}) receitasDoPlano(
    List<Map<String, dynamic>> doMes, List<Map<String, dynamic>> doMesAnterior) {
  final certas = [
    for (final r in doMesAnterior)
      if (pagaOMesSeguinte(r)) {...r, 'do_mes_anterior': true},
    for (final r in doMes)
      if ((r['tipo'] ?? 'dinheiro') == 'dinheiro' && !pagaOMesSeguinte(r)) r,
    for (final r in doMes)
      if (r['tipo'] == 'eventual' && r['recebido'] == true && r['destino'] != 'reserva') r,
  ];
  return (
    certas: certas,
    incertas: [
      for (final r in doMes)
        if (r['tipo'] == 'eventual' && r['recebido'] != true) r,
      for (final r in doMes)
        if (r['tipo'] == 'vale') r,
    ],
  );
}

/// Conta que na verdade é fatura de cartão ("Fatura Banco", "Cartão Fulano").
bool ehContaDeFatura(Map<String, dynamic> c) {
  final n = semAcento(c['nome']);
  return n.startsWith('fatura') || n.startsWith('cartao ');
}

/// Contas do plano: fixos e boletos do mês, sem as faturas, por vencimento.
List<Map<String, dynamic>> contasDoPlano(
    List<Map<String, dynamic>> fixos, List<Map<String, dynamic>> boletos, Map<String, dynamic> detalhes) {
  final contas = [
    for (final c in juntarContas(fixos, boletos))
      if (!ehContaDeFatura(c))
        if (detalhes[(c['id'] ?? c['_id']).toString()] case final Map d)
          {...c, 'planejado': d['planejado'], 'boleto': d['boleto'], 'pago_info': d['pago']}
        else
          c,
  ];
  return contas..sort((a, b) => diaDaConta(a).compareTo(diaDaConta(b)));
}

String semAcento(Object? s) {
  const de = 'áàâãéêíóôõúç', para = 'aaaaeeiooouc';
  var t = (s?.toString() ?? '').toLowerCase().trim();
  for (var i = 0; i < de.length; i++) {
    t = t.replaceAll(de[i], para[i]);
  }
  return t;
}

/// De onde veio o valor de uma conta de consumo (energia, água, gás) que ainda
/// não tem boleto. Null = valor certo ou escolhido pela pessoa.
String? comoFoiEstimada(Map<String, dynamic> conta, List<Map<String, dynamic>> todosFixos) {
  if (conta['pago'] == true || conta['boleto'] != null) return null;
  if (!const {'energia', 'luz', 'agua', 'gas'}.contains(semAcento(conta['nome']))) return null;
  final antes = [
    for (final f in todosFixos)
      if (f['deleted_at'] == null && f['nome'] == conta['nome'] && (f['mes'] as String).compareTo(conta['mes'] as String? ?? '') < 0) f,
  ]..sort((a, b) => (a['mes'] as String).compareTo(b['mes'] as String));
  if (antes.isEmpty) return null;
  final ultimas = antes.length > 3 ? antes.sublist(antes.length - 3) : antes;
  bool igual(double v) => (v - _n(conta['valor'])).abs() < 0.01;
  if (igual(ultimas.fold(0.0, (s, f) => s + _n(f['valor'])) / ultimas.length)) return 'média das últimas contas';
  return igual(_n(ultimas.last['valor'])) ? 'valor da última conta' : null;
}
