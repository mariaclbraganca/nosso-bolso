/// Receitas e o Planejador: escolhe a próxima refeição pela despensa, pelo que
/// a pessoa evita, pelo jejum, pelo treino, pelo exame e pelo dia dela.
library;

import 'alimentos.dart';
import 'exames.dart';

const momentos = {'cafe': 'Café da manhã', 'almoco': 'Almoço', 'lanche': 'Lanche', 'jantar': 'Jantar'};

class Receita {
  const Receita(this.nome, this.itens, this.minutos, this.passos, {this.leve = false, this.casa});
  final String nome;
  final Itens itens;
  final int minutos;
  final List<String> passos;
  final bool leve;

  /// Preenchido quando é do caderno da família.
  final ReceitaCasa? casa;

  Set<Grupo> get grupos => gruposDe(itens);
  bool get proteina => grupos.contains(Grupo.proteina);
  Set<String> get despensa => {for (final k in itens.keys) if (alimentos[k]!.despensa != null) alimentos[k]!.despensa!};
}

/// Do jeito que a pessoa escreveu; o app só reconhece os alimentos.
class ReceitaCasa {
  const ReceitaCasa({required this.chave, required this.ingredientes, this.modo = '', this.momentos = const ['almoco', 'jantar'], this.serve = 3, this.nota = '', this.por = '', this.feita = 0, this.naoReconhecidos = const []});
  final String chave, ingredientes, modo, nota, por;
  final List<String> momentos, naoReconhecidos;
  final int serve, feita;
}

const receitasBase = [
  Receita('Frango grelhado, arroz e legumes', {'frango': 1, 'arroz': 4, 'legumes': 3}, 20,
      ['Tempere o frango com sal, alho e limão.', 'Grelhe por uns 5 minutos de cada lado, até não ter parte rosada.', 'Refogue os legumes na mesma frigideira e sirva com o arroz.']),
  Receita('Ovos mexidos com legumes', {'ovos': 2, 'legumes': 3}, 10, ['Refogue os legumes picados até ficarem macios.', 'Junte os ovos batidos e mexa em fogo baixo até firmarem.'], leve: true),
  Receita('Arroz, feijão e ovo', {'arroz': 4, 'feijao': 1, 'ovos': 1}, 10, ['Aqueça o arroz e o feijão.', 'Frite ou cozinhe o ovo até a gema firmar.']),
  Receita('Iogurte com fruta e aveia', {'iogurte': 1, 'fruta': 1, 'aveia': 2}, 3, ['Pique a fruta.', 'Misture com o iogurte e cubra com a aveia.'], leve: true),
  Receita('Arroz e feijão com legumes', {'arroz': 4, 'feijao': 1, 'legumes': 3}, 15, ['Cozinhe os legumes no vapor ou refogue com alho.', 'Sirva com o arroz e o feijão bem quentes.']),
  Receita('Sopa de legumes', {'sopa': 2}, 30, ['Refogue alho e cebola.', 'Junte os legumes picados e água até cobrir.', 'Cozinhe até ficarem macios e acerte o sal.']),
  Receita('Fruta com aveia', {'fruta': 1, 'aveia': 2}, 2, ['Pique a fruta e cubra com a aveia.'], leve: true),
];

final _tempero = RegExp(r'\bsal\b|alho|cebola|pimenta|oregano|cheiro|salsinha|limao|\bagua\b|tempero|acafrao|curcuma|canela|coentro|vinagre');

/// Monta a receita da família a partir do que foi guardado.
Receita receitaDaCasa(Map<String, dynamic> m) {
  final itens = <String, double>{}, nao = <String>[], ing = '${m['ingredientes'] ?? ''}';
  for (final linha in ing.split('\n').map((l) => l.trim()).where((l) => l.isNotEmpty)) {
    final r = entender(linha);
    r.itens.isEmpty ? nao.add(linha) : r.itens.forEach((k, _) => itens[k] = alimentos[k]!.padrao);
  }
  final mom = [for (final x in (m['momentos'] as List?) ?? const []) if (momentos.containsKey(x)) '$x'];
  int n(String k, int p) => (m[k] as num?)?.round() ?? p;
  return Receita('${m['nome']}', itens, n('minutos', 20), [for (final p in '${m['modo'] ?? ''}'.split('\n')) if (p.trim().isNotEmpty) p.trim()],
      leve: mom.contains('cafe') || mom.contains('lanche'),
      casa: ReceitaCasa(
          chave: '${m['chave']}', ingredientes: ing, modo: '${m['modo'] ?? ''}', momentos: mom.isEmpty ? const ['almoco', 'jantar'] : mom,
          serve: n('serve', 3), nota: '${m['nota'] ?? ''}', por: '${m['por'] ?? ''}', feita: n('feita', 0), naoReconhecidos: nao));
}

/// Tudo que a escolha leva em conta. Ligação desligada chega aqui como "não".
class Momento {
  const Momento({required this.hora, this.tem = const {}, this.evita = const [], this.naoGosta = const [], this.gruposHoje = const {}, this.feitas = const [],
      this.emJejum = false, this.fezForca = false, this.diaDeForca = false, this.semanaCheia = false, this.alvos = const [], this.mesExame, this.freio = '', this.anticoagulante = false});
  final int hora;
  final Set<String> tem;
  final List<String> evita, naoGosta, feitas, alvos;
  final Set<Grupo> gruposHoje;
  final bool emJejum, fezForca, diaDeForca, semanaCheia, anticoagulante;
  final String? mesExame;
  final String freio;

  /// A próxima refeição do dia que ainda não foi registrada.
  String? get proxima {
    final q = refeicaoDaHora(hora);
    if (!feitas.contains(q)) return q;
    return refeicoes.skip(refeicoes.indexOf(q) + 1).where((x) => !feitas.contains(x)).firstOrNull;
  }

  static const _parecidos = {'frango': ['frango', 'carne'], 'legumes': ['legumes', 'salada', 'sopa'], 'iogurte': ['iogurte', 'leite', 'queijo'], 'fruta': ['fruta', 'banana']};
  List<String> desgosta(Receita r) => [for (final n in naoGosta) if ((_parecidos[n] ?? [n]).any(r.itens.containsKey)) n];
  bool pode(Receita r) => contem(r.itens, evita).isEmpty && desgosta(r).isEmpty;
  List<String> falta(Receita r) => [for (final d in r.despensa) if (!tem.contains(d)) d];
  List<String> alvosDe(Receita r) => [for (final k in alvos) if (marcadores[k]!.alimentos.any(r.itens.containsKey)) k];
  Set<Grupo> novos(Receita r) => r.grupos.difference(gruposHoje);
}

/// As receitas possíveis agora, da melhor para a menos indicada.
List<Receita> planejar(Momento m, List<Receita> todas) {
  final q = m.proxima, cedo = q == refeicoes[0] || q == refeicoes[2];
  double nota(Receita r) =>
      m.novos(r).length +
      (m.fezForca && r.proteina ? 2 : 0) +
      ((m.emJejum || cedo) == r.leve ? 1.5 : 0) +
      (r.casa == null ? 0 : q == null || r.casa!.momentos.any((x) => momentos[x] == q) ? 1 : -4) +
      m.alvosDe(r).length * 1.5;
  final l = [for (final r in todas) if (r.itens.isNotEmpty && m.pode(r) && m.falta(r).isEmpty) (r, nota(r))];
  final ordem = {for (var i = 0; i < l.length; i++) l[i].$1: i};
  l.sort((a, b) => a.$2 == b.$2 ? ordem[a.$1]!.compareTo(ordem[b.$1]!) : b.$2.compareTo(a.$2));
  return [for (final x in l) x.$1];
}

/// Ingredientes que o app não controla na despensa.
List<String> conferirEmCasa(Receita r) => [
      if (r.casa != null) ...[
        for (final k in r.itens.keys) if (alimentos[k]!.despensa == null && !const ['azeite', 'cafe'].contains(k)) alimentos[k]!.nome.toLowerCase(),
        for (final l in r.casa!.naoReconhecidos) if (!_tempero.hasMatch(limpar(l))) l,
      ],
    ];
