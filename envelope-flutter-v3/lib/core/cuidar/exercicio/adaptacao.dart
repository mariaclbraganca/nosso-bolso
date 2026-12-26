/// O treino segue o que a pessoa deu conta, nunca o calendário. Aliviar é
/// automático e dá para desfazer; movimento novo e semana maior, o app pergunta.
library;

import 'movimentos.dart';
import 'perfil_treino.dart';

part 'adaptacao_treino.dart';
part 'adaptacao_tempo.dart';

typedef Mudanca = ({String t, String q, bool leve});

/// Onde a pessoa está em um grupo: passo da trilha e repetições a mais.
class Grupo {
  Grupo({this.passo = 0, this.extra = 0, this.bom = 0, this.dificil = 0, this.vez = 0, this.feitos = 0});
  factory Grupo.de(Map<String, dynamic> m) {
    int n(String k) => (m[k] as num?)?.round() ?? 0;
    return Grupo(passo: n('p'), extra: n('x'), bom: n('bom'), dificil: n('dif'), vez: n('v'), feitos: n('f'));
  }
  /// Ponto de partida, pelo que a descoberta do corpo mostrou.
  factory Grupo.inicial(String g, int? nivel) =>
      Grupo(passo: (nivel ?? 0) > 0 && passosDoGrupo[g]!.length > 1 ? 1 : 0, extra: (nivel ?? 0) < 0 ? -2 : 0);
  int passo, extra, bom, dificil, vez, feitos;
  Map<String, dynamic> get json => {'p': passo, 'x': extra, 'bom': bom, 'dif': dificil, 'v': vez, 'f': feitos};
}

int _limite(int x) => x < -4 ? -4 : x;

class Adaptacao {
  Adaptacao(this.perfil, [Map<String, dynamic>? m]) {
    m ??= (perfil.dados['ad'] as Map?)?.cast<String, dynamic>() ?? const {};
    int n(String k) => (m![k] as num?)?.round() ?? 0;
    List<String> l(String k) => [for (final x in (m![k] as List?) ?? const []) '$x'];
    grupos = _lerGrupos(m['g']);
    _dur = n('dur');
    _dias = n('dias');
    incompletos = n('inc');
    fraca = n('fraca');
    forte = n('forte');
    volta = n('volta');
    treinos = n('n');
    duro = n('duro');
    falta = l('falta');
    propostas = l('props').where(passosDoGrupo.containsKey).toList();
    maior = (m['sem'] as Map?)?.cast<String, int>();
    log = [for (final x in (m['log'] as List?) ?? const []) (t: '${x['t']}', q: '${x['q']}', leve: x['l'] == true)];
    novo = '${m['novo'] ?? ''}';
    antes = (m['desf'] as Map?)?.cast<String, dynamic>();
    fechada = DateTime.tryParse('${m['fechada']}');
    semVolta = m['sem_volta'] as String?;
  }

  final PerfilTreino perfil;
  late Map<String, Grupo> grupos;
  late int _dur, _dias, incompletos, fraca, forte, volta, treinos, duro;

  /// O que ficou de fora do último treino; o próximo começa por aí.
  late List<String> falta, propostas;

  /// Proposta de semana maior: {'dias': 3} ou {'dur': 10}.
  Map<String, int>? maior;
  late List<Mudanca> log;
  late String novo;
  Map<String, dynamic>? antes;

  /// Segunda-feira da última semana já conferida.
  DateTime? fechada;

  /// Data do último treino cuja volta mais leve a pessoa dispensou.
  String? semVolta;

  Map<String, Grupo> _lerGrupos(Object? g) => {
        for (final k in passosDoGrupo.keys)
          k: (g as Map?)?[k] != null
              ? Grupo.de((g![k] as Map).cast<String, dynamic>())
              : Grupo.inicial(k, perfil.niveis[k]),
      };

  Map<String, dynamic> get json => {
        'g': {for (final e in grupos.entries) e.key: e.value.json},
        'dur': _dur, 'dias': _dias, 'inc': incompletos, 'fraca': fraca, 'forte': forte, 'volta': volta, 'n': treinos, 'duro': duro,
        'falta': falta, 'props': propostas, 'sem': maior, 'novo': novo, 'desf': antes,
        'log': [for (final x in log) {'t': x.t, 'q': x.q, 'l': x.leve}],
        'fechada': fechada?.toIso8601String(), 'sem_volta': semVolta,
      };

  int get dur => _dur > 0 ? _dur : perfil.minimo;
  int get dias => _dias > 0 ? _dias : (perfil.confianca == 'nao' ? 2 : 3);
  int get curto => perfil.minimo < dur ? perfil.minimo : dur;
  int passo(String g) => perfil.leve ? 0 : grupos[g]!.passo;
  int extra(String g) {
    final e = grupos[g];
    return e == null ? 0 : (perfil.leve && e.extra > 0 ? 0 : e.extra);
  }

  /// "8 repetições" ou "25 segundos".
  String alvo(String mov, String g) {
    final m = movimentos[mov]!;
    return m.segundos != null ? '${(m.segundos! + extra(g) * 2.5).round()} segundos' : '${m.reps! + extra(g)} repetições';
  }

  Map<String, dynamic> get _foto => {'g': {for (final e in grupos.entries) e.key: e.value.json}, 'dur': _dur, 'dias': _dias};

  List<Mudanca> _anotar(List<Mudanca> m, Map<String, dynamic> foto) {
    antes = m.any((x) => x.leve) ? {...foto, 'n': m.length} : null;
    if (m.isNotEmpty) novo = m.first.t;
    log = [...m, ...log].take(12).toList();
    return m;
  }
}
