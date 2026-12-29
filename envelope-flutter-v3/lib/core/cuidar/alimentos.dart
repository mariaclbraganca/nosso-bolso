/// Alimentos em gramas, os cinco grupos e o que a pessoa evita.
/// Por dentro a conta segue em medidas caseiras, como as refeições antigas;
/// na tela e no que se guarda, valem os gramas (gramas.dart).
/// Os números de energia são estimativas por medida; só aparecem para
/// quem pediu para ver (conta_calorias.dart).
library;

import 'alimento_proprio.dart';
import 'alimentos_tabela.dart';
import 'frutas.dart';
import 'gramas.dart';
export 'alimento_proprio.dart';
export 'alimentos_tabela.dart';
export 'frutas.dart';
export 'gramas.dart';

/// O que se pode evitar.
const restricoes = {'leite': 'Leite', 'gluten': 'Glúten', 'ovo': 'Ovo', 'peixe': 'Peixe e frutos do mar', 'carne': 'Carne e frango'};

/// Os oito itens que o app acompanha na despensa.
const itensDespensa = {
  'ovos': 'Ovos', 'frango': 'Frango', 'feijao': 'Feijão', 'arroz': 'Arroz', 'legumes': 'Legumes', 'iogurte': 'Iogurte', 'fruta': 'Frutas', 'aveia': 'Aveia',
};

typedef Itens = Map<String, double>;

Set<Grupo> gruposDe(Itens i) => {for (final k in i.keys) if (alimentos[k]!.grupo != null) alimentos[k]!.grupo!};

/// Restrições que aparecem neste prato.
List<String> contem(Itens i, Iterable<String> evita) =>
    [for (final e in evita) if (i.keys.any((k) => alimentos[k]!.tem.contains(e))) e];

/// "a, b e c"
String junta(List<String> l) => l.length < 2 ? l.join() : '${l.sublist(0, l.length - 1).join(', ')} e ${l.last}';

/// Nome curto do prato, pelos alimentos principais.
String nomeDoPrato(Itens i) {
  final l = [for (final k in i.keys) if (!const ['azeite', 'cafe'].contains(k) || i.length == 1) alimentos[k]!.nome];
  if (l.isEmpty) return 'Refeição';
  return l.length > 3 ? '${l.sublist(0, 3).join(', ')} e mais' : junta(l);
}

String limpar(String t) {
  const de = 'áàâãäéèêëíìîïóòôõöúùûüçñ', para = 'aaaaaeeeeiiiiooooouuuucn';
  return t.toLowerCase().split('').map((c) => de.contains(c) ? para[de.indexOf(c)] : c).join();
}

const _numeros = {'meia': .5, 'meio': .5, 'um': 1.0, 'uma': 1.0, 'dois': 2.0, 'duas': 2.0, 'tres': 3.0, 'quatro': 4.0, 'cinco': 5.0, 'seis': 6.0};
final _separa = RegExp(r',(?!\d)|;|\n|\.(?=\s|$)|\s(?:e|com|mais)\s(?!mei[ao](?:\s+(?:de|com|e)\b|\s*$|\s*[,;\n.]))', caseSensitive: false);

/// Medida e fermento não são comida: "colher de sopa" não é sopa, "fermento
/// para bolo" não é bolo. "1 xícara de café" sozinho continua sendo café.
final _naoEComida = RegExp(
    r'\((?:de )?(?:sopa|cha|cafe|sobremesa)\)|\b(?:colher(?:es)?|colherinhas?|c\.?) (?:de |das? de )?(?:sopa|cha|sobremesa)\b'
    r'|\b(?:colher(?:es)?|xicaras?) (?:de )?(?:cha|cafe)(?= (?:de|do|da|cheias?|rasas?)\b)|\bfermento\b.*');

/// Comidas que o app sozinho não conhece e trocaria por outra: "pão de queijo"
/// não é queijo. Melhor dizer que não sabe.
final _naoTroca = RegExp(r'\b(?:biscoit(?:o|os|inho|inhos)|bolachas?|p(?:ao|aes|aozinho|aezinhos) de queijo)\b');

/// O alimento da frase: vale a palavra mais comprida. "Suco de laranja" e "bolo
/// de maçã" não são fruta: ali quem manda é o que vem antes.
String? _qual(String s) {
  if (_naoTroca.hasMatch(s)) return null;
  String? achado, antes;
  var tamanho = 0, onde = 0, primeiro = s.length;
  alimentos.forEach((k, a) {
    if (a is AlimentoProprio) return;
    for (final w in a.palavras.split('|')) {
      final m = RegExp('\\b$w(s|es)?\\b').firstMatch(s);
      if (m == null) continue;
      if (w.length > tamanho) (achado, tamanho, onde) = (k, w.length, m.start);
      if (a.grupo != Grupo.fruta && k != 'salada' && m.start < primeiro) (antes, primeiro) = (k, m.start);
    }
  });
  return achado != null && alimentos[achado]!.grupo == Grupo.fruta && primeiro < onde ? antes : achado;
}

/// Entende "150 g de arroz" e também "2 ovos, arroz e meia banana". O que não reconhece volta em [nao].
({Itens itens, List<String> nao}) entender(String texto) {
  final itens = <String, double>{}, nao = <String>[];
  for (final p in texto.split(_separa).map((x) => x.trim()).where((x) => x.isNotEmpty)) {
    final s = limpar(p).replaceAll(_naoEComida, ' ');
    final k = _qual(s);
    if (k == null) {
      nao.add(p);
      continue;
    }
    final n = RegExp(r'\d+(?:[.,]\d+)?').firstMatch(s)?.group(0), peso = gramasNoTexto(s), monte = gramasDoMonte(k, s);
    if (peso != null) {
      itens[k] = deGramas(k, peso);
      continue;
    }
    var v = n != null ? double.parse(n.replaceAll(',', '.')) : s.split(RegExp(r'\s+')).map((w) => _numeros[w]).whereType<double>().firstOrNull;
    if (v != null && v >= 1 && RegExp(r'\be mei[ao]\b').hasMatch(s)) v += .5;
    final a = alimentos[k]!;
    if (monte != null) {
      itens[k] = deGramas(k, monte * (v ?? 1));
      continue;
    }
    // Uva e jabuticaba se contam às dezenas.
    itens[k] = (((v ?? a.padrao) * 2).round() / 2).clamp(a.passo, frutas.containsKey(k) && a.peso < 15 ? 60 : 12).toDouble();
  }
  return (itens: itens, nao: nao);
}

const refeicoes = ['Café da manhã', 'Almoço', 'Lanche', 'Jantar'];

/// Qual refeição combina com a hora.
String refeicaoDaHora(int h) => h < 5 ? 'Lanche' : h < 11 ? refeicoes[0] : h < 15 ? refeicoes[1] : h < 18 ? refeicoes[2] : refeicoes[3];

/// O que o app comenta depois de guardar. Nunca corrige nem pune.
String reagir(Itens i, {bool fezForca = false}) {
  final g = gruposDe(i);
  if (g.isEmpty) return 'Anotado. Comer também é prazer, e está tudo bem.';
  if (fezForca && g.contains(Grupo.proteina)) return 'Proteína depois da força. Era isso que o corpo queria!';
  if (g.contains(Grupo.graos) && g.contains(Grupo.feijao)) return 'Arroz com feijão ${g.length > 2 ? 'e mais cor no prato' : 'no prato'}. Dupla campeã!';
  if (g.length > 2) return '${g.length} grupos numa refeição só. Que prato bonito!';
  if (g.contains(Grupo.fruta)) return 'Fruta já deixa o dia mais leve.';
  if (g.contains(Grupo.verde)) return 'Verdura no prato é cor, fibra e vitamina.';
  if (g.contains(Grupo.feijao)) return 'Feijão sustenta por mais tempo.';
  if (g.contains(Grupo.proteina)) return 'Proteína ajuda o músculo a se recuperar.';
  return 'Uma boa base, que sustenta.';
}
