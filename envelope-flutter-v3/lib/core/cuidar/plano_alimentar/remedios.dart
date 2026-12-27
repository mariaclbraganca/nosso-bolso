/// Os remédios pelo nome. Reconhece, pergunta quando é só parecido e nunca
/// troca sozinho. Aqui não há dose nem conselho de tomar ou parar.
library;

const _classes = {
  'sono': 'Zolpidem=stilnox|Alprazolam=frontal|Clonazepam=rivotril|Diazepam=valium|Lorazepam=lorax|Bromazepam=lexotan|Zopiclona=imovane|Eszopiclona|Trazodona=donaren|Quetiapina=seroquel',
  'litio': 'Lítio=carbolitium|Carbonato de lítio',
  'conv': 'Carbamazepina=tegretol|Fenitoína=hidantal|Fenobarbital=gardenal|Valproato=depakote|Ácido valproico=depakene|Topiramato|Lamotrigina',
  'imao': 'Tranilcipromina=parnate',
  'coag': 'Varfarina=marevan',
  'metf': 'Metformina=glifage',
  'omep': 'Omeprazol|Pantoprazol|Esomeprazol',
  'diur': 'Hidroclorotiazida|Furosemida=lasix|Espironolactona|Prednisona|Prednisolona',
  'tire': 'Levotiroxina=puran|Euthyrox',
  'glic': 'Insulina|Glibenclamida|Gliclazida=diamicron|Glimepirida',
  'glp': 'Semaglutida=ozempic|Liraglutida=saxenda|Tirzepatida=mounjaro',
  'estat': 'Sinvastatina|Atorvastatina',
  'press': 'Losartana|Enalapril|Captopril',
};

const _com = 'áàâãäéèêëíìîïóòôõöúùûüç', _sem = 'aaaaaeeeeiiiiooooouuuuc';

/// Só letras, sem acento e sem letra dobrada: "Zoolpidem" vira "zolpidem".
String limpaNome(String t) {
  final b = StringBuffer();
  var antes = '';
  for (var c in t.toLowerCase().split('')) {
    final i = _com.indexOf(c);
    if (i >= 0) c = _sem[i];
    if (!RegExp('[a-z]').hasMatch(c) || c == antes) continue;
    b.write(antes = c);
  }
  return '$b';
}

typedef RemedioLido = ({String nome, String classe, bool certo});

final List<({String busca, String nome, String classe})> _nomes = [
  for (final e in _classes.entries)
    for (final x in e.value.split('|'))
      for (final n in x.split('=')) (busca: limpaNome(n), nome: x.split('=').first, classe: e.key),
];

int _distancia(String a, String b) {
  var linha = [for (var j = 0; j <= b.length; j++) j];
  for (var i = 1; i <= a.length; i++) {
    final nova = [i];
    for (var j = 1; j <= b.length; j++) {
      final troca = linha[j - 1] + (a[i - 1] == b[j - 1] ? 0 : 1);
      nova.add([nova[j - 1] + 1, linha[j] + 1, troca].reduce((x, y) => x < y ? x : y));
    }
    linha = nova;
  }
  return linha.last;
}

/// Nome ou marca iguais: certo. Parecido: a tela pergunta. Outro: null.
RemedioLido? reconheceRemedio(String texto) {
  final b = limpaNome(texto.replaceAll(RegExp(r'\d+[.,]?\d*\s*(mcg|mg|ml|g)?\b', caseSensitive: false), ''));
  for (final n in _nomes) {
    if (n.busca == b) return (nome: n.nome, classe: n.classe, certo: true);
  }
  if (b.length < 5) return null;
  var melhor = _nomes.first, d = 99;
  for (final n in _nomes) {
    final x = _distancia(b, n.busca);
    if (x < d) (melhor, d) = (n, x);
  }
  return d <= (b.length > 6 ? 2 : 1) ? (nome: melhor.nome, classe: melhor.classe, certo: false) : null;
}

/// "zolpidem, alprazolam e dipirona" vira três nomes.
List<String> separaRemedios(String t) =>
    [for (final x in t.split(RegExp(r'[,;\n+/]|\s+e\s+', caseSensitive: false))) if (limpaNome(x).isNotEmpty) x.trim()];

class RemedioDaPessoa {
  const RemedioDaPessoa(this.nome, {this.classe = '', this.vez = '', this.conferido = false});
  factory RemedioDaPessoa.deJson(Map m) =>
      RemedioDaPessoa('${m['n'] ?? ''}', classe: '${m['c'] ?? ''}', vez: '${m['f'] ?? ''}', conferido: m['ok'] == true);
  final String nome, classe;

  /// 'dia', 'as' (só às vezes) ou vazio.
  final String vez;

  /// A pessoa disse que o nome é esse mesmo, embora pareça outro.
  final bool conferido;

  /// O remédio parecido que a tela ainda precisa perguntar.
  RemedioLido? get duvida => classe.isEmpty && !conferido ? reconheceRemedio(nome) : null;

  /// Enquanto há dúvida, vale o cuidado do parecido.
  String get cuidado => classe.isNotEmpty ? classe : duvida?.classe ?? '';
  RemedioDaPessoa copia({String? nome, String? classe, String? vez, bool? conferido}) =>
      RemedioDaPessoa(nome ?? this.nome, classe: classe ?? this.classe, vez: vez ?? this.vez, conferido: conferido ?? this.conferido);
  Map<String, dynamic> get json => {'n': nome, 'c': classe, 'f': vez, if (conferido) 'ok': true};
  String get quando => switch (vez) { 'dia' => 'todo dia', 'as' => 'só às vezes', _ => 'não disse quando' };
}

/// O que a pessoa escreveu, já reconhecido; sem repetir o que está na lista.
List<RemedioDaPessoa> juntarRemedios(List<RemedioDaPessoa> l, String texto) {
  final o = [...l];
  for (final t in separaRemedios(texto)) {
    final x = reconheceRemedio(t), nome = x?.certo == true ? x!.nome : t;
    if (!o.any((y) => limpaNome(y.nome) == limpaNome(nome))) o.add(RemedioDaPessoa(nome, classe: x?.certo == true ? x!.classe : ''));
  }
  return o;
}
