/// Alimentos com medida caseira, os cinco grupos e o que a pessoa evita.
/// Os números de energia são estimativas por medida; só aparecem em faixa e
/// só para quem pediu para ver.
library;

import 'alimentos_tabela.dart';
export 'alimentos_tabela.dart';

/// O que se pode evitar.
const restricoes = {'leite': 'Leite', 'gluten': 'Glúten', 'ovo': 'Ovo', 'peixe': 'Peixe e frutos do mar', 'carne': 'Carne e frango'};

/// Os oito itens que o app acompanha na despensa.
const itensDespensa = {
  'ovos': 'Ovos', 'frango': 'Frango', 'feijao': 'Feijão', 'arroz': 'Arroz', 'legumes': 'Legumes', 'iogurte': 'Iogurte', 'fruta': 'Frutas', 'aveia': 'Aveia',
};

typedef Itens = Map<String, double>;

/// Lê o que foi guardado, ignorando o que o app não conhece.
Itens itensDe(Object? m) => {
      for (final e in ((m as Map?) ?? const {}).entries)
        if (alimentos.containsKey(e.key) && e.value is num && (e.value as num) > 0) '${e.key}': (e.value as num).toDouble(),
    };

Set<Grupo> gruposDe(Itens i) => {for (final k in i.keys) if (alimentos[k]!.grupo != null) alimentos[k]!.grupo!};

/// Restrições que aparecem neste prato.
List<String> contem(Itens i, Iterable<String> evita) =>
    [for (final e in evita) if (i.keys.any((k) => alimentos[k]!.tem.contains(e))) e];

/// "a, b e c"
String junta(List<String> l) => l.length < 2 ? l.join() : '${l.sublist(0, l.length - 1).join(', ')} e ${l.last}';

/// "4 colheres", "meia concha", "1 pote e meio"... sem fração de matemática.
String medida(String k, double v) {
  final a = alimentos[k]!, nome = v > 1 ? a.varias : a.uma;
  final meio = RegExp(r'^(pires|pegador|fil|bife|pote|copo|peda|fio)').hasMatch(a.uma) ? 'meio' : 'meia';
  final inteiro = v.floor(), quebra = v - inteiro >= .25;
  if (inteiro == 0) return '$meio $nome';
  return '$inteiro ${inteiro == 1 && quebra ? a.uma : nome}${quebra ? ' e $meio' : ''}';
}

/// Foto e medida caseira não pesam comida: por isso é sempre uma faixa larga.
(int, int) faixa(Itens i) {
  final s = i.entries.fold(0.0, (t, e) => t + alimentos[e.key]!.energia * e.value);
  return ((s * .7 / 10).round() * 10, (s * 1.35 / 10).round() * 10);
}

String faixaTexto(Itens i) {
  final (a, b) = faixa(i);
  return 'entre $a e $b calorias';
}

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

/// Entende "2 ovos, arroz e meia banana". O que não reconhece volta em [nao].
({Itens itens, List<String> nao}) entender(String texto) {
  final itens = <String, double>{}, nao = <String>[];
  for (final p in texto.split(_separa).map((x) => x.trim()).where((x) => x.isNotEmpty)) {
    final s = limpar(p).replaceAll(_naoEComida, ' ');
    String? achado;
    var tamanho = 0;
    alimentos.forEach((k, a) {
      for (final w in a.palavras.split('|')) {
        if (w.length > tamanho && RegExp('\\b$w(s|es)?\\b').hasMatch(s)) {
          achado = k;
          tamanho = w.length;
        }
      }
    });
    final k = achado;
    if (k == null) {
      nao.add(p);
      continue;
    }
    // Peso ou volume ("500 g de frango") não é quantidade de medidas.
    final sem = s.replaceAll(RegExp(r'\d+(?:[.,]\d+)?\s*(?:kg|g|gramas?|ml|l|litros?)\b'), ' ');
    final n = RegExp(r'\d+(?:[.,]\d+)?').firstMatch(sem)?.group(0);
    var v = n != null ? double.parse(n.replaceAll(',', '.')) : sem.split(RegExp(r'\s+')).map((w) => _numeros[w]).whereType<double>().firstOrNull;
    if (v != null && v >= 1 && RegExp(r'\be mei[ao]\b').hasMatch(s)) v += .5;
    final a = alimentos[k]!;
    itens[k] = (((v ?? a.padrao) * 2).round() / 2).clamp(a.passo, 12).toDouble();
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
