/// Anamnese: as opções das dez perguntas e o que o app faz com cada resposta.
/// As respostas são só da pessoa; aqui não há diagnóstico nem prescrição.
library;

import 'alimentos.dart';

const objetivos = <String, (String, String)>{
  'melhor': ('Comer melhor', 'Uma coisa de cada vez, sem proibir nada.'),
  'energia': ('Ter mais energia', 'Vou cuidar para você não passar muitas horas sem comida boa.'),
  'forca': ('Ganhar força', 'Em dia de treino eu lembro da proteína.'),
  'casa': ('Aproveitar o que tem em casa', 'Começo sempre pela sua despensa.'),
};
const condicoes = {
  'pressao': 'Pressão alta', 'colest': 'Colesterol alto', 'anemia': 'Anemia, hoje ou antes', 'estom': 'Gastrite ou refluxo',
  'intest': 'Intestino preso ou solto', 'tire': 'Tireoide', 'bari': 'Cirurgia bariátrica', 'nada': 'Nenhum destes',
};
/// Perguntadas aqui só a quem ainda não respondeu sobre saúde no Jejum ou em Exercícios.
const condicoesSerias = {'diab': 'Diabetes', 'rim': 'Doença dos rins', 'cor': 'Doença do coração', 'grav': 'Gravidez ou amamentação'};
const remedios = {
  'metf': 'Metformina', 'omep': 'Omeprazol ou parecido', 'anti': 'Anticoagulante', 'press': 'Remédio de pressão', 'ferro': 'Ferro',
  'vitd': 'Vitamina D', 'poli': 'Outro suplemento', 'outro': 'Outro remédio', 'nada': 'Nada',
};
const naoGostar = {
  'feijao': 'Feijão', 'legumes': 'Legumes e verduras', 'ovos': 'Ovo', 'frango': 'Frango e carne', 'iogurte': 'Leite e iogurte', 'fruta': 'Frutas', 'aveia': 'Aveia',
};
const rotinas = {'sentado': 'Quase sempre sentado', 'pe': 'Bastante tempo em pé', 'esforco': 'Com esforço físico', 'turno': 'De noite ou em turnos'};
const sinais = {
  'cansaco': 'Cansaço quase todo dia', 'cabelo': 'Queda de cabelo', 'caimb': 'Câimbras', 'azia': 'Azia', 'preso': 'Intestino preso', 'sono': 'Sono ruim', 'nada': 'Nenhum',
};
const diaComum = {'pao': 'Pão, café, leite', 'casa': 'Comida de casa', 'fora': 'Comida de fora', 'beliscos': 'Beliscos', 'nada': 'Costumo pular'};

/// Casos em que quem ajusta a alimentação é o médico ou nutricionista.
const casosGraves = {
  'peito': 'dor no peito', 'ar': 'falta de ar', 'tont': 'tontura forte', 'cor': 'doença do coração', 'diab': 'diabetes',
  'rim': 'doença dos rins', 'grav': 'gravidez ou amamentação', 'cir': 'cirurgia recente',
};

/// "Nenhum" tira os outros, e marcar outro tira o "nenhum".
List<String> alternar(List<String> l, String k) =>
    l.contains(k) ? [for (final x in l) if (x != k) x] : k == 'nada' ? ['nada'] : [for (final x in l) if (x != 'nada') x, k];

List<String> nomes(Map<String, String> o, List<String> l) => [for (final k in l) if (k != 'nada' && o.containsKey(k)) o[k]!];

/// O que a pessoa contou, vindo das seções guardadas.
class Anamnese {
  Anamnese({Map<String, dynamic> respostas = const {}, Map<String, dynamic> comida = const {}, List<dynamic> saude = const []})
      : _r = respostas, _c = comida, saude = [for (final s in saude) '$s'];
  final Map<String, dynamic> _r, _c;

  /// Casos marcados na entrevista, única para Exercícios, Jejum e Alimentação.
  final List<String> saude;

  static List<String> _l(Object? v) => [for (final x in (v as List?) ?? const []) '$x'];
  int? _n(String k) => (_r[k] as num?)?.round();

  bool get feita => _r['ok'] == true;

  /// Pergunta em que a pessoa parou, se deixou para depois.
  int? get meio => _n('meio');
  int? get idade => _n('idade');
  int? get altura => _n('altura');
  num? get peso => _r['peso'] as num?;
  bool? get menstrua => _r['menstrua'] as bool?;
  List<String> get condicao => _l(_r['cond']);
  List<String> get remedio => _l(_r['rem']);
  List<String> get naoGosta => _l(_r['nao']);
  String? get rotina => _r['rot'] as String?;
  List<String> get sente => _l(_r['sin']);

  /// {'0': 'pao', ...}: o que costuma comer em cada refeição.
  Map<String, String> get dia => {for (final e in ((_r['dia'] as Map?) ?? const {}).entries) '${e.key}': '${e.value}'};

  String? get objetivo => _c['obj'] as String?;
  List<String> get evita => [for (final e in _l(_c['evita'])) if (restricoes.containsKey(e)) e];

  List<String> get graves => [for (final k in casosGraves.keys) if (saude.contains(k) || condicao.contains(k)) casosGraves[k]!];
  bool get anticoagulante => remedio.contains('anti');

  /// Menor de idade ou história difícil com a comida: calorias ficam escondidas.
  bool get semCalorias => _c['trava'] == true || (idade != null && idade! < 18) || saude.contains('comer') || saude.contains('menor');

  /// Quando existe, o app para de sugerir porção.
  String get freio => graves.isEmpty && !condicao.contains('bari')
      ? ''
      : 'Pelo que você contou, quem ajusta sua alimentação é o seu médico ou nutricionista. Eu ajudo com receitas e registro.';

  /// O que o app entendeu, e o que muda por causa disso.
  List<(String, String)> get entendi {
    final o = objetivos[objetivo], uso = nomes(remedios, [for (final k in remedio) if (k == 'metf' || k == 'omep') k]);
    final s = nomes(sinais, sente);
    return [
      if (o != null) o,
      if (evita.isNotEmpty) ('Sem ${junta([for (final e in evita) restricoes[e]!.toLowerCase()])}', 'Fica fora de toda sugestão.'),
      if (nomes(naoGostar, naoGosta).isNotEmpty) ('Não gosta de ${junta(nomes(naoGostar, naoGosta)).toLowerCase()}', 'Não aparece nas ideias.'),
      if (uso.isNotEmpty) (junta(uso), 'Uso longo pode baixar a B12. Vale perguntar ao médico sobre esse exame.'),
      if (anticoagulante)
        ('Anticoagulante', 'Não vou sugerir aumentar verduras escuras de repente. Mantenha o de sempre e fale com o médico.'),
      if (condicao.contains('pressao')) ('Pressão alta', 'Nas receitas, prefira tempero e ervas no lugar do sal.'),
      if (dia['0'] == 'nada') ('Pula o café da manhã', 'Não vou insistir. Combino com o seu jejum.'),
      if (s.isNotEmpty) ('Sente ${junta(s).toLowerCase()}', 'Anotado para a sua consulta. A comida sozinha pode não explicar.'),
      if (freio.isNotEmpty) ('Cuidado extra', freio),
    ];
  }

  String get corpo => [if (idade != null) '$idade anos', if (altura != null) '$altura cm', if (peso != null) '${'$peso'.replaceAll('.', ',')} kg'].join(', ');

  /// As respostas, na ordem das perguntas, para o "Seu retrato".
  List<(String, String)> get resumo => [
        ('Objetivo', objetivos[objetivo]?.$1 ?? ''),
        ('Corpo', corpo),
        ('Saúde', junta([...graves, ...nomes(condicoes, condicao)])),
        ('Remédios e suplementos', junta(nomes(remedios, remedio))),
        ('Não pode comer', junta([for (final e in evita) restricoes[e]!])),
        ('Não gosta', junta(nomes(naoGostar, naoGosta))),
        ('Rotina', rotinas[rotina] ?? ''),
        ('Dia comum', dia.isEmpty ? '' : '${dia.length} ${dia.length == 1 ? 'refeição contada' : 'refeições contadas'}'),
        ('Como se sente', junta(nomes(sinais, sente))),
      ];
}

/// Confere o corpo. Devolve a frase de correção ou null.
String? conferirCorpo(String idade, String altura, String peso) {
  bool fora(String t, num a, num b) {
    if (t.trim().isEmpty) return false;
    final v = num.tryParse(t.trim().replaceAll(',', '.'));
    return v == null || v < a || v > b;
  }

  if (fora(idade, 5, 110)) return 'Confira a idade.';
  if (fora(altura, 90, 230)) return 'Confira a altura, em centímetros. Ex.: 170';
  if (fora(peso, 20, 300)) return 'Confira o peso, ou deixe em branco.';
  return null;
}
