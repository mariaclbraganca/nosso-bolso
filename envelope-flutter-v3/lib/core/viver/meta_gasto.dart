/// Meta de gasto: um alvo menor que o limite, em um gasto por mês. Ela não
/// muda o limite nem o "Pode gastar" e nada é separado sem a pessoa confirmar.
library;

import 'dart:math' as math;

class MetaGasto {
  const MetaGasto({required this.mes, required this.envelopeId, required this.alvo, this.destino = '', this.separado});
  static MetaGasto? deJson(String mes, Object? j) => j is! Map || j['envelope_id'] == null || j['alvo'] is! num
      ? null
      : MetaGasto(mes: mes, envelopeId: '${j['envelope_id']}', alvo: (j['alvo'] as num).toDouble(), destino: '${j['destino'] ?? ''}', separado: (j['separado'] as num?)?.toDouble());
  final String mes, envelopeId;
  final double alvo;

  /// 'meta:<id>' ou 'env:<id>'; vazio = decide no fim do mês.
  final String destino;

  /// Quanto separou no fim do mês. null = ainda não respondeu.
  final double? separado;

  Map<String, dynamic> get json => {'envelope_id': envelopeId, 'alvo': alvo, if (destino.isNotEmpty) 'destino': destino, if (separado != null) 'separado': separado};
  MetaGasto fechar(double v) => MetaGasto(mes: mes, envelopeId: envelopeId, alvo: alvo, destino: destino, separado: v);
}

enum Folego { tranquilo, atencao, apertado }

/// A conta de um gasto no mês.
class ContaDaMeta {
  const ContaDaMeta({required this.limite, required this.gasto, required this.dia, required this.diasNoMes});
  final double limite, gasto;
  final int dia, diasNoMes;

  double get ritmo => gasto / dia * diasNoMes;
  double get passo => limite >= 1000 ? 50 : 10;

  /// Nunca abaixo do que já foi gasto: seria uma meta perdida ao nascer.
  double get minimo => ((gasto + .01) / passo).ceil() * passo;
  bool get cabe => minimo < limite;
  double get sugerido => cabe ? math.max(minimo, (limite * .87 / passo).round() * passo) : limite;
  double mudar(double alvo, int passos) => (alvo + passos * passo).clamp(math.min(minimo, limite), limite);

  int get diasQueFaltam => diasNoMes - dia + 1;

  /// O que dá para gastar em sete dias, ou até o mês acabar se faltar menos.
  double porSemana(double alvo) => math.max(0, alvo - gasto) / diasQueFaltam * math.min(7, diasQueFaltam);
  Folego folego(double alvo) => alvo < ritmo * .85 ? Folego.apertado : alvo <= ritmo ? Folego.atencao : Folego.tranquilo;
}

/// Uma ideia só, para o tipo de gasto. null quando não há uma que sirva.
String? ideiaParaGastarMenos(String nome) {
  final n = nome.toLowerCase();
  bool tem(String p) => RegExp(p).hasMatch(n);
  if (tem('mercado|feira|açougue|hortifr')) return 'ir ao mercado uma vez por semana, com a lista pronta';
  if (tem('ifood|delivery|lanche|restaurante|comida|fora')) return 'deixar uma comida pronta para os dias sem força';
  if (tem('combust|gasolina|transporte|uber|carro')) return 'juntar duas saídas em uma só';
  if (tem('roupa|compra|presente')) return 'esperar um dia antes de comprar';
  return null;
}
