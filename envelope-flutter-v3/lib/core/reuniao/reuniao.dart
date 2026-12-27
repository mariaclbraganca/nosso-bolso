/// A reunião de domingo, como a família a vê: combinados, comida da casa e
/// movimento somado. O dinheiro vem de [RelatorioSemana]; aqui não há saldo.
library;

import '../cuidar/horarios.dart';

typedef Mapa = Map<String, dynamic>;

const maximoDeCombinados = 3;
const comoFoi = {'fez': 'Fizemos', 'parte': 'Uma parte', 'nao': 'Não deu'};

class Combinado {
  const Combinado({required this.chave, required this.texto, this.quem = '', required this.dia, this.como, this.em});
  Combinado.de(Map j)
      : chave = '${j['chave']}', texto = '${j['texto'] ?? ''}', quem = '${j['quem'] ?? ''}', como = j['como'] as String?,
        dia = DateTime.tryParse('${j['dia']}') ?? DateTime(2026), em = DateTime.tryParse('${j['em']}');
  final String chave, texto;

  /// Vazio = todos juntos.
  final String quem;
  final DateTime dia;
  final String? como;
  final DateTime? em;

  Mapa get envio => {'texto': texto, 'quem': quem, 'dia': chaveDia(dia), 'como': como};
  Mapa get json => {...envio, 'chave': chave, if (em != null) 'em': chaveDia(em!)};
  Combinado com({String? quem, DateTime? dia, String? Function()? como}) =>
      Combinado(chave: chave, texto: texto, quem: quem ?? this.quem, dia: dia ?? this.dia, como: como == null ? this.como : como(), em: em);
}

class Movimento {
  Movimento.de(Object? j) : _m = j is Map ? j : const {};
  final Map _m;
  int _n(String k) => (_m[k] as num?)?.round() ?? 0;
  int get treinos => _n('treinos');
  int get caminhadas => _n('caminhadas');
  int get bicicleta => _n('bicicleta');
  int get total => treinos + caminhadas + bicicleta;

  /// "3 treinos e 1 caminhada".
  String get texto {
    String um(int n, String s, String p) => n == 0 ? '' : '$n ${n == 1 ? s : p}';
    final l = [for (final x in [um(treinos, 'treino', 'treinos'), um(caminhadas, 'caminhada', 'caminhadas'), um(bicicleta, 'vez de bicicleta', 'vezes de bicicleta')]) if (x.isNotEmpty) x];
    return l.isEmpty ? 'nenhum movimento marcado' : l.length == 1 ? l.first : '${l.sublist(0, l.length - 1).join(', ')} e ${l.last}';
  }
}

typedef DomingoGuardado = ({DateTime dia, double gasto, int industrializadas, int movimentos});

/// O que o servidor guarda. Vazia, quando ele ainda não respondeu.
class Reuniao {
  const Reuniao(this.m);
  final Mapa m;
  bool get lida => m.isNotEmpty;

  int get hora => (m['hora'] as num?)?.round() ?? 18;
  Mapa? get mudou => (m['mudou'] as Map?)?.cast<String, dynamic>();

  List<Combinado> get combinados => [for (final c in (m['combinados'] as List?) ?? const []) Combinado.de(c as Map)];

  /// Os combinados de hoje são novos; os de antes são para contar como foi.
  List<Combinado> novos(DateTime hoje) => [for (final c in combinados) if (c.em == soDia(hoje)) c];
  List<Combinado> anteriores(DateTime hoje) => [for (final c in combinados) if (c.em != null && c.em!.isBefore(soDia(hoje))) c];

  Map get _comida => (m['comida'] as Map?) ?? const {};
  List<int> _tres(String k) => [for (final x in (_comida[k] as List?) ?? const [0, 0, 0]) (x as num).round()];

  /// [naturais, simples, industrializadas], contadas nos cupons.
  List<int> get comida => _tres('agora');
  List<int> get comidaAntes => _tres('antes');
  bool get temFolha => _comida['folha'] == true;
  List<String> get estragou => [for (final x in (_comida['estragou'] as List?) ?? const []) '$x'];

  Movimento get movimento => Movimento.de(m['movimento']);
  Movimento get eu => Movimento.de(m['eu']);
  String get meuId => '${(m['eu'] as Map?)?['id'] ?? ''}';
  bool get mostroMinhaSemana => (m['eu'] as Map?)?['mostra'] == true;
  List<({String nome, Movimento movimento})> get outros =>
      [for (final o in (m['outros'] as List?) ?? const []) (nome: '${(o as Map)['nome']}', movimento: Movimento.de(o))];

  /// {id: nome}
  Map<String, String> get moradores => {for (final p in (m['moradores'] as List?) ?? const []) '${(p as Map)['id']}': '${p['nome']}'.split(' ').first};
  String nomeDe(String quem) => quem.isEmpty ? 'Todos juntos' : quem == meuId ? 'Você' : moradores[quem] ?? 'Alguém da casa';

  List<DomingoGuardado> get semanas => [
        for (final s in ((m['semanas'] as List?) ?? const []).cast<Map>())
          if (DateTime.tryParse('${s['data']}') case final DateTime d)
            (dia: d, gasto: (s['gasto'] as num?)?.toDouble() ?? 0, industrializadas: (s['industrializadas'] as num?)?.round() ?? 0, movimentos: (s['movimentos'] as num?)?.round() ?? 0),
      ];

  Reuniao com(Mapa muda) => Reuniao({...m, ...muda});
  Reuniao comCombinado(Combinado c) =>
      com({'combinados': [for (final x in combinados) if (x.chave == c.chave) c.json else x.json, if (!combinados.any((x) => x.chave == c.chave)) c.json]});
  Reuniao semCombinado(String chave) => com({'combinados': [for (final x in combinados) if (x.chave != chave) x.json]});
}
