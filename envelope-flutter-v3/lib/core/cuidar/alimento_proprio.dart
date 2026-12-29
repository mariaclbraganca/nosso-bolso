/// Comida com o nome que a pessoa escreveu, fora da tabela do app. Nunca vira
/// outra comida: "biscoito de queijo" continua biscoito de queijo.
/// Uma medida são sempre 100 g, para a conta não mudar quando o peso muda.
library;

import 'alimentos.dart';

class AlimentoProprio extends Alimento {
  AlimentoProprio(String nome, {this.varios = '', this.kcal, Grupo? grupo, List<String> tem = const [], this.base = '', this.estimada = false, this.parecido = ''})
      : super(nome, 'porção', 'porções', .5, 100, kcal ?? 0, grupo ?? alimentos[base]?.grupo, '', tem: tem);

  /// Calorias em 100 g; null é comida que ninguém conhece: fica só o nome.
  final int? kcal;

  /// [base]: o alimento da tabela que é a mesma coisa, para vitaminas e despensa.
  final String varios, base, parecido;

  /// As calorias não são da tabela para esta comida exata.
  final bool estimada;

  String get chave => 'x_${apelido(nome)}_${kcal ?? 'sem'}';

  /// De onde vem o valor, para a tela.
  String get origem => kcal == null
      ? 'Não conheço esta comida. Guardo só o nome'
      : !estimada
          ? 'Tabela TACO'
          : parecido.isEmpty
              ? 'Valor estimado'
              : 'Valor estimado, parecido com ${parecido.replaceAll(',', '').toLowerCase()}';

  Map<String, dynamic> get json => {'n': nome, 'v': varios, 'k': kcal, 'gr': grupo?.name ?? '', 'tem': tem, 'base': base, 'est': estimada, 'par': parecido};

  static AlimentoProprio? ler(Object? j) {
    if (j is! Map || '${j['n'] ?? ''}'.trim().isEmpty) return null;
    final k = j['k'], b = '${j['base'] ?? ''}';
    return AlimentoProprio('${j['n']}',
        varios: '${j['v'] ?? ''}', kcal: k is num ? k.round().clamp(0, 900) : null, grupo: grupoDe('${j['gr']}'),
        tem: [for (final x in (j['tem'] as List?) ?? const []) '$x'], base: alimentos[b] is AlimentoProprio || !alimentos.containsKey(b) ? '' : b, estimada: j['est'] == true, parecido: '${j['par'] ?? ''}');
  }

  /// Passa a ser conhecida pelo app inteiro e devolve a chave.
  String registrar() {
    alimentos[chave] = this;
    return chave;
  }
}

Grupo? grupoDe(String nome) => Grupo.values.where((g) => g.name == nome).firstOrNull;

/// "Biscoito de queijo" vira "biscoito-de-queijo", igual com ou sem acento.
String apelido(String nome) {
  final s = limpar(nome).replaceAll(RegExp('[^a-z0-9]+'), '-').replaceAll(RegExp(r'^-|-$'), '');
  final curto = s.length > 40 ? s.substring(0, 40) : s;
  return curto.isEmpty ? 'comida' : curto;
}

/// O alimento da tabela que responde por esta chave, ou ela mesma.
String baseDe(String k) => switch (alimentos[k]) { AlimentoProprio(base: final b) when b.isNotEmpty => b, _ => k };
