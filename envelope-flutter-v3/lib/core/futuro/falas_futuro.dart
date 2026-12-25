/// O que o time diz nos próximos meses e nas parcelas. Geronimo avisa, Astrix
/// orienta, Happy dá foco e Sweet comemora, sempre com os números da família.
library;

import '../../ui/theme/nb_theme.dart' show brl;
import '../plano/falas.dart' show AcaoFala, Fala;
import '../providers/unicorn_team.dart';
import 'futuro_base.dart';

Fala fala(UnicornType quem, UnicornMood humor, String texto) => (quem: quem, humor: humor, texto: texto, acao: AcaoFala.nenhuma);

/// "A", "A e B", "A, B e C".
String juntarNomes(List<String> n) => n.length < 2 ? n.join() : '${n.take(n.length - 1).join(', ')} e ${n.last}';

double _valor(Map<String, dynamic> c) => ((c['valor'] as num?) ?? 0).toDouble();

List<Fala> falasDosMeses(FuturoBase b, CenarioFuturo cenario) {
  final r = b.resultado(0, cenario), alivio = b.parcelas(0) - b.parcelas(mesesNaTela - 1);
  final dif = b.media3Meses - b.orcado;
  return [
    r < -0.004
        ? fala(UnicornType.geronimo, UnicornMood.thinking,
            '${b.nomeInicio(0)} começa faltando ${brl(-r)}. Estou avisando agora porque ainda dá tempo de ajustar.')
        : fala(UnicornType.sweet, UnicornMood.celebrate, '${b.nomeInicio(0)} fecha com sobra de ${brl(r)}. Que orgulho!'),
    if (alivio > 0.5)
      fala(UnicornType.sweet, UnicornMood.love,
          'As parcelas que terminam até ${b.nome(mesesNaTela - 1)} aliviam ${brl(alivio)} por mês. É conquista de vocês!'),
    if (dif > 0.5)
      fala(
          UnicornType.astrix,
          UnicornMood.thinking,
          cenario == CenarioFuturo.orcado
              ? 'Esta conta supõe cumprir o orçado. Gastando como nos últimos 3 meses, cada mês piora ${brl(dif)}.'
              : 'Assim fica se nada mudar. Cumprir o orçado melhora cada mês em ${brl(dif)}.')
    else
      fala(UnicornType.astrix, UnicornMood.wave, 'Nos últimos 3 meses os gastos couberam no orçado. Dá para confiar nesta conta.'),
    fala(UnicornType.happy, UnicornMood.focus,
        'Quer mudar este resultado? Em Simulações dá para testar uma ideia antes de decidir.'),
  ];
}

List<Fala> falasDasParcelas(FuturoBase b) {
  final ativos = compromissosAtivos(b.compromissos, b.mesInicial);
  final parcelas = ativos.parcelas, assinaturas = ativos.assinaturas.fold(0.0, (s, c) => s + _valor(c));
  String fim(Map<String, dynamic> c) => nomeDoMesNoFuturo(ultimoMes(c)!, b.mesInicial);
  final primeiras = [for (final c in parcelas) if (ultimoMes(c) == ultimoMes(parcelas.first)) c];
  return [
    if (primeiras.isEmpty)
      fala(UnicornType.sweet, UnicornMood.celebrate, 'Nenhuma parcela em aberto. Que alívio!')
    else
      fala(
          UnicornType.sweet,
          UnicornMood.celebrate,
          'Em ${fim(primeiras.first)} ${primeiras.length == 1 ? 'termina' : 'terminam'} '
          '${juntarNomes([for (final c in primeiras) '${c['descricao']}'])}. '
          'Depois disso o mês alivia ${brl(primeiras.fold(0.0, (s, c) => s + _valor(c)))}!'),
    if (parcelas.isNotEmpty)
      fala(UnicornType.astrix, UnicornMood.wave,
          'A última parcela é ${parcelas.last['descricao']}, em ${fim(parcelas.last)}. Uma compra parcelada nova empurra esse alívio para a frente.'),
    if (assinaturas > 0)
      fala(UnicornType.geronimo, UnicornMood.thinking,
          'Assinatura não termina sozinha: são ${brl(assinaturas)} por mês, ou ${brl(assinaturas * 12)} por ano.'),
  ];
}

/// Quanto o compromisso ainda pesa de [mesInicial] em diante (assinatura: 1 ano).
double pesoRestante(Map<String, dynamic> c, String mesInicial) {
  if (ehAssinatura(c)) return _valor(c) * 12;
  final total = FuturoBase(mesInicial: mesInicial, receitasDoPrimeiro: const [], receitasFixas: const [], contasFixas: const [],
      compromissos: [c], categorias: const [], media3Meses: 0);
  return [for (var k = 0; k <= total.indice(ultimoMes(c)!); k++) total.parcelas(k)].fold(0.0, (s, v) => s + v);
}

/// Reação a uma parcela editada ou excluída ([depois] null).
Fala reacaoDaParcela(Map<String, dynamic> antes, Map<String, dynamic>? depois, String mesInicial) {
  final d = (depois == null ? 0.0 : pesoRestante(depois, mesInicial)) - pesoRestante(antes, mesInicial);
  if (d > 1) return fala(UnicornType.geronimo, UnicornMood.thinking, 'Atenção: os próximos meses ficam ${brl(d)} mais pesados no total.');
  if (d < -1) return fala(UnicornType.happy, UnicornMood.celebrate, 'Aliviou! São ${brl(-d)} a menos nos próximos meses.');
  return fala(UnicornType.astrix, UnicornMood.wave, 'Salvo. Os próximos meses já mostram.');
}
