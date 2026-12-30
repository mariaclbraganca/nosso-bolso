/// O que a IA entendeu do texto ou da fala. As regras do que fazer com isso
/// ficam aqui: a IA só separa e a pessoa confere.
library;

import 'alimentos.dart';

/// Nomes gerais: trocar o que a pessoa escreveu por eles esconde a comida.
const _gerais = {'doce', 'pizza', 'suco', 'fruta', 'batata', 'legumes', 'salada', 'sopa', 'carne', 'peixe', 'leite', 'azeite', 'farofa', 'macarrao', 'pao'};

typedef PesoDeUm = ({double g, bool pesado});

class ComidaLida {
  const ComidaLida(this.nome, {this.varios = '', this.quantidade, this.conta = false, this.gramas, this.cada, this.varia = false, this.tamanhos = const [], this.chave = '', this.kcal, this.estimada = false, this.parecido = '', this.grupo, this.contem = const []});

  factory ComidaLida.de(Map j) {
    int? n(Object? v) => v is num && v > 0 ? v.round() : null;
    return ComidaLida('${j['nome']}'.trim(),
        varios: '${j['plural'] ?? ''}', quantidade: j['quantidade'] is num && (j['quantidade'] as num) > 0 ? (j['quantidade'] as num).toDouble() : null,
        conta: j['conta'] == true, gramas: n(j['gramas']), cada: n(j['cada']), varia: j['varia'] == true,
        tamanhos: [for (final t in (j['tamanhos'] as List?) ?? const []) if (n(t) case final int g) g],
        chave: alimentos.containsKey(j['chave']) ? '${j['chave']}' : '', kcal: j['kcal'] is num ? (j['kcal'] as num).round() : null, estimada: j['estimada'] == true,
        parecido: '${j['parecido'] ?? ''}', grupo: grupoDe('${j['grupo']}'), contem: [for (final c in (j['contem'] as List?) ?? const []) '$c']);
  }

  static List<ComidaLida> lista(Object? l) => [for (final x in l is List ? l : const []) if (x is Map && '${x['nome'] ?? ''}'.trim().isNotEmpty) ComidaLida.de(x)];

  final String nome, varios, chave, parecido;
  final double? quantidade;
  final int? gramas, cada, kcal;
  final bool conta, varia, estimada;
  final List<int> tamanhos;
  final Grupo? grupo;
  final List<String> contem;

  /// A comida da tabela do app, quando a pessoa disse exatamente ela.
  String get _daTabela {
    final a = alimentos[chave];
    if (a == null || _gerais.contains(chave)) return '';
    final n = limpar(nome);
    return n == limpar(a.nome) || a.palavras.split('|').contains(n) ? chave : '';
  }

  /// Só pergunta o tamanho uma vez: depois vale o que a pessoa disse.
  bool precisaPerguntar(PesoDeUm? meu) => kcal != null && gramas == null && varia && tamanhos.length == 3 && meu == null && _daTabela.isEmpty;

  /// O mesmo, com o peso que se sabe de verdade. A contagem sai do nome.
  ComidaLida comGramas(int g) => ComidaLida(nome, varios: varios, gramas: g, chave: chave, kcal: kcal, estimada: estimada, parecido: parecido, grupo: grupo, contem: contem);

  /// "5 biscoitos de queijo" ou "Arroz".
  String get rotulo {
    final q = quantidade;
    if (!conta || q == null) return nome[0].toUpperCase() + nome.substring(1);
    final n = q == q.roundToDouble() ? '${q.round()}' : '$q'.replaceAll('.', ',');
    return '$n ${q > 1 && varios.isNotEmpty ? varios : nome}';
  }

  /// A chave no prato, a quantidade em medidas e se o peso é certo.
  ({String k, double v, bool pesado}) noPrato(PesoDeUm? meu) {
    final daTabela = _daTabela;
    final k = daTabela.isNotEmpty
        ? daTabela
        : AlimentoProprio(nome[0].toUpperCase() + nome.substring(1), varios: varios, kcal: kcal, grupo: grupo, tem: contem, base: chave, estimada: estimada, parecido: parecido).registrar();
    if (gramas != null) return (k: k, v: deGramas(k, gramas!), pesado: true);
    if (meu != null) return (k: k, v: deGramas(k, meu.g * (quantidade ?? 1)), pesado: meu.pesado);
    if (daTabela.isNotEmpty && quantidade == null) return (k: k, v: alimentos[k]!.padrao, pesado: false);
    return (k: k, v: deGramas(k, (cada ?? alimentos[k]!.peso) * (quantidade ?? 1)), pesado: false);
  }
}

/// O nome da refeição: "5 biscoitos de queijo e café".
String nomeLido(List<ComidaLida> l) {
  final n = [for (final (i, c) in l.indexed) i == 0 ? c.rotulo : c.rotulo.toLowerCase()], t = junta(n);
  return t.length > 110 ? '${junta(n.take(3).toList())} e mais' : t;
}
