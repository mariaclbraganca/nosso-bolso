/// Quanto comprar para os dias escolhidos, pelo que a casa costuma usar.
library;

import 'comidas.dart';

/// O que os cupons e os avisos de "acabou" contaram sobre um alimento.
class Ritmo {
  const Ritmo({required this.quanto, required this.de, required this.ate, required this.dias, required this.porDia, this.certo = false});
  final double quanto, porDia;
  final DateTime de, ate;
  final int dias;

  /// A família avisou que acabou; sem isso, vale o dia da compra seguinte.
  final bool certo;

  static Ritmo? deJson(Object? j) {
    if (j is! Map) return null;
    final de = DateTime.tryParse('${j['de']}'), ate = DateTime.tryParse('${j['ate']}'), q = j['quanto'], p = j['por_dia'], d = j['dias'];
    if (de == null || ate == null || q is! num || p is! num || p <= 0 || d is! num) return null;
    return Ritmo(quanto: q.toDouble(), de: de, ate: ate, dias: d.round(), porDia: p.toDouble(), certo: j['certo'] == true);
  }
}

String diasTexto(int n) => n == 1 ? '1 dia' : '$n dias';
String _numero(double v) => v.toStringAsFixed(1).replaceAll('.0', '').replaceAll('.', ',');

/// A conta de um alimento da lista do mercado.
class Compra {
  const Compra(this.chave, {required this.dias, required this.casa, this.ritmo, this.corrigido, this.mudou});
  final String chave;
  final int dias, casa;
  final Ritmo? ritmo;

  /// Uso por dia corrigido pela família em "Dura menos" ou "Dura mais".
  final double? corrigido;

  /// Quantidade que a pessoa escolheu no lugar da sugerida.
  final int? mudou;

  Comida? get _c => comidas[chave];
  bool get aprendeu => _c != null && (corrigido != null || ritmo != null);
  double get porDia => corrigido ?? ritmo?.porDia ?? (_c?.uso ?? 0) * casa / 7;

  /// Nunca mais do que dá para comer antes de estragar.
  int get sugerido {
    final c = _c;
    if (c == null) return 1;
    final d = c.estraga > 0 && c.estraga < dias ? c.estraga : dias;
    final n = (porDia * d / c.vem - .1).ceil();
    return n.clamp(1, 60);
  }

  int get n => mudou ?? sugerido;

  /// Total comprado, na medida do alimento.
  double get total => n * (_c?.vem ?? 1);

  String texto(int n) {
    final c = _c;
    if (c == null) return '$n';
    return c.um == 'kg' ? '${_numero(n * c.vem / 1000)} kg' : '$n ${n == 1 ? c.um : c.varios}';
  }

  String get perto {
    final c = _c;
    return c == null || c.peso == 0 ? '' : 'Perto de ${(total / c.peso).round()} ${c.plural}';
  }

  /// O pedaço em que se conta a duração: "1 kg", "1 caixa de 1 litro".
  String get medida => _c == null ? '1' : _c!.um == 'kg' ? '1 kg' : '1 ${_c!.um}';
  double get _tamanho => _c == null ? 1 : _c!.um == 'kg' ? 1000 : _c!.vem;
  int get dura => (_tamanho / porDia).round().clamp(1, 999);

  /// Uso por dia se durar um pouco mais ou um pouco menos.
  double ajustar(int sentido) {
    final passo = (dura * .2).round().clamp(1, 60);
    return _tamanho / (dura + sentido * passo).clamp(1, 999);
  }

  String get porque {
    final c = _c;
    if (c == null) return 'Alimento novo. Ainda não sei quanto vocês usam.';
    if (mudou != null && mudou != sugerido) return 'Você mudou. Eu tinha sugerido ${texto(sugerido)}.';
    if (c.estraga > 0 && c.estraga < dias) return 'Só para ${diasTexto(c.estraga)}, porque estraga. Depois, compre mais.';
    if (aprendeu) return 'Na sua casa, $medida dura uns ${diasTexto(dura)}.';
    return 'Ainda estou aprendendo quanto vocês usam.${const {'frango', 'carne-bovina', 'peixe'}.contains(chave) ? ' Guarde no congelador.' : ''}';
  }

  /// A quantidade do cupom em palavras: "3,2 kg", "7 litros", "2 pacotes".
  String get quantoVeio {
    final c = _c, q = ritmo?.quanto ?? 0;
    if (c == null) return _numero(q);
    if (c.um == 'kg' || c.um.contains(' g') || c.um.contains('kg')) return q >= 1000 ? '${_numero(q / 1000)} kg' : '${q.round()} g';
    if (c.um.contains('litro') || c.um == 'garrafa') return q >= 1000 ? '${_numero(q / 1000)} ${q < 2000 ? 'litro' : 'litros'}' : '${q.round()} ml';
    final n = q / c.vem;
    return '${_numero(n)} ${n <= 1 ? c.um : c.varios}';
  }
}
