/// Análise do orçamento do mês: fecha com o que entra? Quais envelopes estão
/// abaixo do que a família costuma gastar? O que ajustar se faltar, e o que
/// fazer com o que sobrar. Só sugere: aplicar muda o orçado na tela, e a
/// pessoa ainda salva (nada de saldo calculado aqui; TRIGGER_IS_LAW).
library;

import 'package:intl/intl.dart';

typedef EnvAnalise = ({String id, String nome, double orcado, double media});

/// [efeito] > 0 libera dinheiro no mês; < 0 consome a sobra.
/// Com [envelopeId] e [alvo], a sugestão tem botão (muda o orçado do envelope).
typedef Sugestao = ({String chave, String titulo, String texto, double efeito, String? envelopeId, double? alvo});

typedef Risco = ({EnvAnalise env, double falta});

class AnaliseOrcamento {
  const AnaliseOrcamento({required this.sobra, required this.riscos, required this.sugestoes});

  /// Entradas − contas − parcelas − orçado (negativo = falta para fechar).
  final double sobra;
  final List<Risco> riscos;
  final List<Sugestao> sugestoes;

  bool get fecha => sobra >= 0;
  double get estouroPrevisto => riscos.fold(0.0, (s, r) => s + r.falta);
}

/// Valor "redondo" da média: sobe para a próxima dezena.
double alvoDaMedia(double media) => (media / 10).ceil() * 10.0;

/// [antes]: orçado de antes das sugestões já aplicadas (chave → valor), para a
/// sugestão continuar na lista com "Desfazer".
AnaliseOrcamento analisarOrcamento({
  required double sobra,
  required List<EnvAnalise> envelopes,
  List<({String nome, double valor})> reservasMensais = const [],
  Map<String, double> antes = const {},
}) {
  final riscos = <Risco>[
    for (final e in envelopes)
      if (e.media >= 40 && e.media - e.orcado >= _max(30, 0.15 * e.media)) (env: e, falta: e.media - e.orcado),
  ]..sort((a, b) => b.falta.compareTo(a.falta));

  final sugs = <Sugestao>[];
  // Ajustar para a média: se falta, baixa quem está acima; se sobra, sobe quem está abaixo.
  for (final e in envelopes) {
    final reduz = 'red-${e.id}', sobe = 'sub-${e.id}';
    final alvo = alvoDaMedia(e.media);
    final baseRed = antes[reduz] ?? e.orcado, baseSub = antes[sobe] ?? e.orcado;
    if ((antes.containsKey(reduz) || (sobra < 0 && e.media > 0)) && baseRed - alvo >= 10) {
      sugs.add((
        chave: reduz,
        titulo: 'Ajustar ${e.nome} para a média',
        texto: 'Previsto ${_r(baseRed)}; vocês gastam em média ${_r(e.media)}.',
        efeito: baseRed - alvo,
        envelopeId: e.id,
        alvo: alvo,
      ));
    }
    final emRisco = riscos.any((r) => r.env.id == e.id);
    if (antes.containsKey(sobe) || (sobra >= 0 && emRisco)) {
      sugs.add((
        chave: sobe,
        titulo: 'Subir ${e.nome} para a média',
        texto: 'Previsto ${_r(baseSub)}, média ${_r(e.media)}: assim a categoria não estoura no meio do mês.',
        efeito: -(alvo - baseSub),
        envelopeId: e.id,
        alvo: alvo,
      ));
    }
  }
  if (sobra < 0) {
    for (final r in reservasMensais.where((r) => r.valor > 0)) {
      sugs.add((chave: 'pausa-${r.nome}', titulo: 'Pausar a reserva ${r.nome} este mês', texto: 'A meta atrasa um mês.', efeito: r.valor, envelopeId: null, alvo: null));
    }
    sugs.add((
      chave: 'cobrir',
      titulo: 'Cobrir o restante com a reserva',
      texto: 'Se ainda faltar, usar a reserva de emergência e repor nos próximos meses.',
      efeito: -sobra,
      envelopeId: null,
      alvo: null,
    ));
  } else if (sobra >= 50) {
    sugs.add((chave: 'emerg', titulo: 'Reforçar a reserva de emergência', texto: 'Metade da sobra vai para a reserva, no Patrimônio.', efeito: sobra / 2, envelopeId: null, alvo: null));
    sugs.add((chave: 'antecipar', titulo: 'Antecipar uma parcela ou uma meta', texto: 'Um quarto da sobra adianta a parcela que termina primeiro ou a meta mais próxima.', efeito: sobra / 4, envelopeId: null, alvo: null));
  }
  return AnaliseOrcamento(sobra: sobra, riscos: riscos, sugestoes: sugs);
}

double _max(double a, double b) => a > b ? a : b;
final _fmt = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$', decimalDigits: 2);
String _r(double v) => _fmt.format(v);
