/// Humor do Astrix no Início de Finanças, tirado da situação do mês.
/// Usa a mesma prioridade das falas (falas.dart), para o que ele diz e a cara
/// que ele faz nunca se contradizerem.
library;

import '../../ui/theme/nb_theme.dart' show brl;
import '../providers/unicorn_team.dart';
import 'falas.dart';
import 'plano_mes.dart';

enum HumorFinancas {
  /// Envelope estourado ou mês que não fecha: solta fumaça pelo nariz.
  bravo,

  /// Conta vencendo em até 2 dias: sai correndo.
  correndo,

  /// Gastando acima do ritmo do mês: pensativo.
  preocupado,

  /// Compras esperando envelope: acena chamando.
  chamando,

  /// Contas pagas, mês coberto ou com sobra: sorri e pula.
  feliz,

  /// Nada a dizer.
  tranquilo,
}

typedef SituacaoAstrix = ({HumorFinancas humor, String texto, AcaoFala acao});

SituacaoAstrix situacaoDoAstrix(Fala? fala, LimiteMes l) {
  if (fala != null) {
    final humor = switch ((fala.quem, fala.humor)) {
      (UnicornType.geronimo, UnicornMood.chaos) => HumorFinancas.bravo,
      (UnicornType.geronimo, _) => HumorFinancas.correndo,
      (UnicornType.astrix, UnicornMood.thinking) => HumorFinancas.preocupado,
      (UnicornType.astrix, _) => HumorFinancas.chamando,
      (UnicornType.sweet, _) => HumorFinancas.feliz,
      _ => HumorFinancas.tranquilo,
    };
    return (humor: humor, texto: fala.texto, acao: fala.acao);
  }
  if (l.resultadoProjetado < -0.005) {
    return (
      humor: HumorFinancas.bravo,
      texto: 'Do jeito que está, o mês não fecha: faltam ${brl(-l.resultadoProjetado)}.',
      acao: AcaoFala.nenhuma,
    );
  }
  if (l.resultadoProjetado > 0.005) {
    return (humor: HumorFinancas.feliz, texto: 'O mês está fechando com folga. Bom trabalho!', acao: AcaoFala.nenhuma);
  }
  return (humor: HumorFinancas.tranquilo, texto: 'Tudo em ordem por aqui.', acao: AcaoFala.nenhuma);
}
