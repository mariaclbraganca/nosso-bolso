import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../cuidar/alimentos.dart';
import '../cuidar/despensa/comidas.dart';
import '../cuidar/despensa/compra.dart';
import '../cuidar/horarios.dart';
import 'casa_provider.dart' show GuardadoNotifier;
import 'cuidar_provider.dart' show Mapa;

/// O que é da casa: os alimentos, os convites de mesa e quem mora aqui.
class Casa {
  const Casa(this.json);
  final Mapa json;

  /// Os alimentos que esta família conhece. Cópia do app anterior só tinha oito itens.
  Map<String, Mapa> get lista {
    final novo = json['alimentos'] as Map?;
    final m = novo ?? {for (final e in ((json['despensa'] as Map?) ?? const {}).entries) if (comidas.containsKey(e.key)) e.key: e.value};
    return {for (final e in m.entries) if (novo != null || (e.value as Map)['tem'] != null) '${e.key}': (e.value as Map).cast<String, dynamic>()};
  }

  /// true tem, false acabou, null ninguém sabe.
  bool? tem(String k) => lista[k]?['tem'] as bool?;
  Map<String, bool?> get situacao => {for (final e in lista.entries) e.key: e.value['tem'] as bool?};
  String nome(String k) => comidas[k]?.nome ?? '${lista[k]?['nome'] ?? k}';
  String grupo(String k) => comidas[k]?.grupo ?? (gruposComida.containsKey(lista[k]?['grupo']) ? '${lista[k]!['grupo']}' : 'novo');

  /// {grupo: [alimentos]}, na ordem da tela.
  Map<String, List<String>> get porGrupo {
    final l = lista.keys.toList()..sort((a, b) => limpar(nome(a)).compareTo(limpar(nome(b))));
    return {for (final g in gruposComida.keys) if (l.any((k) => grupo(k) == g)) g: [for (final k in l) if (grupo(k) == g) k]};
  }

  /// Todos os nomes que a pessoa pode escrever: os da casa primeiro.
  Map<String, String> get nomes => {for (final k in lista.keys) k: nome(k), for (final e in comidas.entries) e.key: e.value.nome};
  /// A família pediu para comprar, mesmo sem ter acabado.
  bool levar(String k) => lista[k]?['levar'] == true;
  List<String> get paraComprar => [for (final e in situacao.entries) if (e.value == false || levar(e.key)) e.key];
  List<String> get faltando => [for (final e in situacao.entries) if (e.value == false) e.key];

  /// Do que está em casa, os itens que a escolha de receitas da família usa.
  Set<String> get itens => json['alimentos'] == null
      ? {for (final e in ((json['despensa'] as Map?) ?? const {}).entries) if ((e.value as Map)['tem'] == true) '${e.key}'}
      : {for (final e in situacao.entries) if (e.value == true) if (alimentos[comidas[e.key]?.prato]?.despensa case final String d) d};

  /// Alimentos em casa que entram neste item do prato.
  List<String> doPrato(String prato) => [for (final e in situacao.entries) if (e.value == true && serveDe(prato, comidas[e.key]?.prato ?? '')) e.key];

  /// Já passou da metade do tempo de guardar.
  Set<String> pertoDeEstragar(DateTime agora) => {
        for (final e in lista.entries)
          if (e.value['tem'] == true && (comidas[e.key]?.estraga ?? 0) > 0)
            if (DateTime.tryParse('${e.value['em']}') case final DateTime em when agora.difference(em).inHours / 24 >= comidas[e.key]!.estraga / 2) e.key,
      };

  int get pessoas => moradores.length + 1;
  Compra compra(String k, int dias, {int? mudou}) => Compra(k,
      dias: dias, casa: pessoas, ritmo: Ritmo.deJson(lista[k]?['ritmo']), corrigido: (lista[k]?['por_dia'] as num?)?.toDouble(), mudou: mudou);

  List<Mapa> _l(String k) => [for (final x in (json[k] as List?) ?? const []) (x as Map).cast<String, dynamic>()];
  List<Mapa> get mesa => _l('mesa');
  List<Mapa> get moradores => _l('moradores');
  List<Mapa> get restricoes => _l('restricoes');
}

class CasaNotifier extends GuardadoNotifier<Casa> {
  Future<void> _fila = Future.value();

  @override
  String get nome => 'casa';
  @override
  Casa get vazio => const Casa({});
  @override
  Casa ler(Object json) => Casa((json as Map).cast<String, dynamic>());
  @override
  Object escrever(Casa v) => v.json;
  @override
  Future<Object> buscar() => api.casa();

  /// {batata: {tem: true, quanto: 2000}}. Mostra na hora e volta se não guardar.
  /// Os envios vão em ordem: desfazer rápido não chega antes da mudança.
  Future<void> marcar(Map<String, Mapa> pedido) {
    final c = state.valueOrNull ?? vazio, em = chaveDia(DateTime.now()), novo = {...c.lista};
    for (final MapEntry(key: k, value: p) in pedido.entries) {
      if (p['fora'] == true) {
        novo.remove(k);
        continue;
      }
      final m = {...?novo[k], for (final x in const ['nome', 'grupo', 'por_dia']) if (p[x] != null) x: p[x], if (p.containsKey('tem')) ...{'tem': p['tem'], 'em': em}};
      if (p['por_dia'] == 0) m.remove('por_dia');
      if (p.containsKey('levar') || p.containsKey('tem')) m.remove('levar');
      if (p['levar'] == true) m['levar'] = true;
      novo[k] = m;
    }
    return mudar(Casa({...c.json, 'alimentos': novo}), () => _fila = _fila.catchError((_) {}).then((_) => api.marcarAlimentos(pedido)));
  }

  /// O pedido que devolve estes alimentos ao que eram antes.
  Map<String, Mapa> comoEstava(Iterable<String> chaves) {
    final c = state.valueOrNull ?? vazio;
    return {
      for (final k in chaves)
        k: c.lista.containsKey(k)
            ? {'tem': c.tem(k), 'fora': false, if (!comidas.containsKey(k)) ...{'nome': c.nome(k), 'grupo': c.grupo(k)}}
            : {'fora': true, if (!comidas.containsKey(k)) ...{'grupo': 'novo'}},
    };
  }

  Future<void> responder(String id) {
    final c = state.valueOrNull ?? vazio;
    return mudar(Casa({...c.json, 'mesa': [for (final m in c.mesa) if (m['id'] != id) m]}), () => api.responderMesa(id));
  }
}

final casaProvider = AsyncNotifierProvider<CasaNotifier, Casa>(CasaNotifier.new);
