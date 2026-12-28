/// Receitas e o Planejador: escolhe a próxima refeição pela despensa, pelo que
/// a pessoa evita, pelo jejum, pelo treino, pelo exame e pelo dia dela.
library;

import 'alimentos.dart';
import 'despensa/comidas.dart' as c show comidas;
import 'despensa/preparo.dart';
import 'despensa/receitas_guiadas.dart';
import 'exames.dart';
import 'nutrientes_prato.dart';

export 'despensa/receitas_guiadas.dart';

const momentos = {'cafe': 'Café da manhã', 'almoco': 'Almoço', 'lanche': 'Lanche', 'jantar': 'Jantar'};

class Receita {
  const Receita(this.nome, this.itens, this.minutos, this.passos, {this.leve = false, this.casa, this.guia});
  final String nome;
  final Itens itens;
  final int minutos;
  final List<String> passos;
  final bool leve;

  /// Preenchido quando é do caderno da família.
  final ReceitaCasa? casa;

  /// Preenchido quando o app ensina passo a passo.
  final Guia? guia;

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
      this.emJejum = false, this.fezForca = false, this.diaDeForca = false, this.semanaCheia = false, this.alvos = const [], this.mesExame, this.freio = '', this.anticoagulante = false, this.comidas, this.perto = const {}, this.recentes = const {}, this.pouco = const {}});
  final int hora;
  final Set<String> tem;
  final List<String> evita, naoGosta, feitas, alvos;
  final Set<Grupo> gruposHoje;
  final bool emJejum, fezForca, diaDeForca, semanaCheia, anticoagulante;
  final String? mesExame;
  final String freio;

  /// Despensa detalhada: true tem, false acabou, null ninguém sabe mais.
  final Map<String, bool?>? comidas;

  /// Alimentos perto de estragar, e comidas dos últimos dias.
  final Set<String> perto, recentes;

  /// Vitaminas e minerais que apareceram pouco na semana.
  final Set<String> pouco;

  /// Falta mesmo? Na dúvida, a raposa só pede para conferir.
  bool _nao(String k) {
    final x = c.comidas[k], dispensa = dispensaveis.contains(k) || x?.grupo == 'tempero';
    if (comidas == null) return !dispensa && !tem.contains(alimentos[x?.prato]?.despensa);
    return comidas!.containsKey(k) ? comidas![k] == false && !dispensa : !dispensa;
  }

  /// O que não tem (ou nunca apareceu) mas não impede a comida.
  List<String> daSem(Receita r) => [
        for (final k in r.guia?.ing.keys ?? const <String>[])
          if (comidas != null && !_nao(k) && (comidas!.containsKey(k) ? comidas![k] == false : c.comidas[k]?.grupo != 'tempero')) k,
      ];

  /// Pode dizer "tem tudo em casa" sem medo de errar.
  bool temTudo(Receita r) => falta(r).isEmpty && conferir(r).isEmpty && daSem(r).isEmpty;

  /// O principal da receita que talvez não tenha mais.
  List<String> conferir(Receita r) => [
        for (final k in r.guia?.ing.keys ?? const <String>[])
          if (comidas?.containsKey(k) == true && comidas![k] == null && !dispensaveis.contains(k) && c.comidas[k]?.grupo != 'tempero') k,
      ];

  /// A próxima refeição do dia que ainda não foi registrada.
  String? get proxima {
    final q = refeicaoDaHora(hora);
    if (!feitas.contains(q)) return q;
    return refeicoes.skip(refeicoes.indexOf(q) + 1).where((x) => !feitas.contains(x)).firstOrNull;
  }

  static const _parecidos = {'frango': ['frango', 'carne'], 'legumes': ['legumes', 'salada', 'sopa'], 'iogurte': ['iogurte', 'leite', 'queijo'], 'fruta': ['fruta', 'banana']};
  List<String> desgosta(Receita r) => [for (final n in naoGosta) if ((_parecidos[n] ?? [n]).any((x) => r.itens.keys.any((k) => serveDe(x, k)))) n];
  bool pode(Receita r) => contem(r.itens, evita).isEmpty && desgosta(r).isEmpty;
  List<String> falta(Receita r) => r.guia != null ? [for (final k in r.guia!.ing.keys) if (_nao(k)) k] : [for (final d in r.despensa) if (!tem.contains(d)) d];
  List<String> alvosDe(Receita r) => [for (final k in alvos) if (marcadores[k]!.alimentos.any((x) => r.itens.keys.any((i) => serveDe(x, i)))) k];
  Set<Grupo> novos(Receita r) => r.grupos.difference(gruposHoje);
}

/// O quanto uma receita combina com este momento da pessoa.
double notaDe(Momento m, Receita r) {
  final q = m.proxima, cedo = q == refeicoes[0] || q == refeicoes[2];
  return m.novos(r).length +
      (m.fezForca && r.proteina ? 2 : 0) +
      ((m.emJejum || cedo) == r.leve ? 1.5 : 0) +
      (r.casa == null ? 0 : q == null || r.casa!.momentos.any((x) => momentos[x] == q) ? 1 : -4) +
      m.alvosDe(r).length * 1.5 +
      notaDosNutrientes(m.pouco, r) +
      (r.guia?.ing.keys.any(m.perto.contains) == true ? 1.5 : 0) + // o que estraga primeiro sai primeiro
      (r.minutos <= 20 ? .5 : 0) -
      m.conferir(r).length -
      m.daSem(r).length * .5 -
      (m.recentes.contains(r.nome) ? 3 : 0);
}

List<Receita> _emOrdem(Momento m, Iterable<Receita> l, double Function(Receita) nota) {
  final n = [for (final (i, r) in l.indexed) (r, nota(r), i)]..sort((a, b) => a.$2 == b.$2 ? a.$3.compareTo(b.$3) : b.$2.compareTo(a.$2));
  return [for (final x in n) x.$1];
}

/// As receitas possíveis agora, da melhor para a menos indicada.
List<Receita> planejar(Momento m, List<Receita> todas) =>
    _emOrdem(m, todas.where((r) => r.itens.isNotEmpty && m.pode(r) && m.falta(r).isEmpty), (r) => notaDe(m, r));

const tiposComida = {
  'semfogo': ('Hoje não consigo cozinhar', 'Sem fogão e quase sem louça'),
  'sempre': ('Comer o de sempre', 'As comidas que você já guardou'),
  'rapido': ('Pronto em até 20 minutos', 'Comida rápida, com fogão'),
  'refeicao': ('Almoço ou jantar', 'Prato completo'),
  'leve': ('Comida leve', 'Para quem quer comer pouco'),
  'lanche': ('Lanche', 'Para comer entre as refeições'),
};
String tipoDaHora(int h) => const ['Almoço', 'Jantar'].contains(refeicaoDaHora(h)) ? 'refeicao' : 'lanche';

/// As comidas que o app ensina, do tipo pedido. Aceita faltar um ingrediente.
List<Receita> escolher(Momento m, String tipo, {List<String> sempre = const []}) => m.comidas?.isEmpty == true ? const [] : _emOrdem(
    m,
    receitasBase.where((r) => (tipo == 'sempre' ? sempre.contains(r.nome) : r.guia!.tipos.contains(tipo)) && m.pode(r) && m.falta(r).length < 2),
    (r) => notaDe(m, r) - m.falta(r).length * 10 + (tipo == 'sempre' && m.recentes.contains(r.nome) ? 3 : 0));

/// Ingredientes que o app não controla na despensa.
List<String> conferirEmCasa(Receita r) => [
      if (r.casa != null) ...[
        for (final k in r.itens.keys) if (alimentos[k]!.despensa == null && !const ['azeite', 'cafe'].contains(k)) alimentos[k]!.nome.toLowerCase(),
        for (final l in r.casa!.naoReconhecidos) if (!_tempero.hasMatch(limpar(l))) l,
      ],
    ];
