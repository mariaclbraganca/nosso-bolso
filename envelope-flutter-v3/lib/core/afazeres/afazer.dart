import '../cuidar/horarios.dart';

typedef Mapa = Map<String, dynamic>;

/// a fazer, feito, deixado pra lá, apagado.
enum Situacao { a, f, l, x }

/// Uma coisa a fazer, só de uma pessoa ou dividida com outras da casa.
class Afazer {
  const Afazer({required this.chave, required this.texto, this.dia, this.quem = const [], this.de = '', this.ok = const [], this.nao = const [], this.importante = false, this.situacao = Situacao.a, this.em});
  Afazer.de(Map j)
      : chave = '${j['chave']}', texto = '${j['texto'] ?? ''}', de = '${j['de'] ?? ''}', importante = j['imp'] == true,
        dia = _data(j['dia']), em = _data(j['em']), quem = _lista(j['quem']), ok = _lista(j['ok']), nao = _lista(j['nao']),
        situacao = Situacao.values.asNameMap()['${j['st']}'] ?? Situacao.a;
  final String chave, texto, de;

  /// null = sem data.
  final DateTime? dia;

  /// Quem participa, quem já disse que sim e quem não pode desta vez.
  final List<String> quem, ok, nao;
  final bool importante;
  final Situacao situacao;

  /// O dia em que foi feito, ou deixado pra lá.
  final DateTime? em;

  static DateTime? _data(Object? s) => DateTime.tryParse('${s ?? ''}');
  static List<String> _lista(Object? l) => [for (final x in (l as List?) ?? const []) '$x'];
  static String _texto(DateTime? d) => d == null ? '' : chaveDia(d);

  bool get aberto => situacao == Situacao.a;
  bool get feito => situacao == Situacao.f;
  bool respondeu(String id) => de == id || ok.contains(id);

  /// O que vai ao criar ou corrigir, e o que vai ao mudar de situação.
  Mapa get envio => {'chave': chave, 'texto': texto, 'dia': _texto(dia), 'quem': quem, 'imp': importante};
  Mapa get estado => {'st': situacao.name, 'dia': _texto(dia), 'em': _texto(em), 'imp': importante};
  Mapa get json => {...envio, ...estado, 'de': de, 'ok': ok, 'nao': nao};

  Afazer com({String? texto, DateTime? Function()? dia, List<String>? quem, List<String>? ok, List<String>? nao, bool? importante, Situacao? situacao, DateTime? Function()? em}) => Afazer(
      chave: chave, de: de, texto: texto ?? this.texto, dia: dia == null ? this.dia : dia(), quem: quem ?? this.quem, ok: ok ?? this.ok, nao: nao ?? this.nao,
      importante: importante ?? this.importante, situacao: situacao ?? this.situacao, em: em == null ? this.em : em());

  Afazer feitoEm(DateTime d) => com(situacao: Situacao.f, em: () => d);
  Afazer fazerEm(DateTime? d) => com(situacao: Situacao.a, dia: () => d, em: () => null);

  /// Conte comigo (true), desta vez não posso (false).
  Afazer resposta(String id, bool? sim) {
    List<String> sem(List<String> l) => [for (final x in l) if (x != id) x];
    return com(quem: [...sem(quem), if (sim != false) id], ok: [...sem(ok), if (sim == true) id], nao: [...sem(nao), if (sim == false) id]);
  }
}

/// Um por linha. Tira marcadores de lista colada: "- pão", "2) leite", "[ ] ovos".
/// "3 ovos" continua "3 ovos".
List<String> umPorLinha(String texto) => [
      for (final l in texto.split('\n'))
        if (l.replaceFirst(RegExp(r'^\s*(?:[-•*]\s+|\[.?\]\s*|\d+[.)]\s+)'), '').trim() case final s when s.isNotEmpty) s.length > 80 ? s.substring(0, 80).trim() : s,
    ];
