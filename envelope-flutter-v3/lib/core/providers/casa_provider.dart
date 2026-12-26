import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../cuidar/cardapio.dart';
import '../cuidar/exames.dart';
import '../cuidar/horarios.dart';
import '../services/cuidar_api_service.dart';
import 'cuidar_provider.dart' show Mapa;
import 'usuarios_provider.dart';

/// Lê do celular na hora e confere com o servidor por trás.
abstract class GuardadoNotifier<T> extends AsyncNotifier<T> {
  String get nome;
  T get vazio;
  T ler(Object json);
  Object escrever(T valor);
  Future<Object> buscar();

  late CuidarApi api;
  String _dono = '';
  var _mudancas = 0;
  String get _chave => 'cuidar_${nome}_v1_$_dono';

  @override
  Future<T> build() async {
    api = ref.watch(cuidarApiProvider);
    final dono = ref.watch(perfilUsuarioLogadoProvider.select((p) => p.valueOrNull?['id'] as String?)) ?? '';
    _dono = dono;
    if (dono.isEmpty) return vazio;
    try {
      final g = (await SharedPreferences.getInstance()).getString(_chave);
      if (g != null) {
        Future.microtask(atualizar);
        return ler(jsonDecode(g) as Object);
      }
    } catch (_) {/* cópia estragada: busca de novo */}
    final v = ler(await buscar());
    await _gravar(v);
    return v;
  }

  Future<void> _gravar(T v) async => (await SharedPreferences.getInstance()).setString(_chave, jsonEncode(escrever(v)));

  Future<void> atualizar() async {
    final dono = _dono, antes = _mudancas;
    try {
      final v = ler(await buscar());
      if (dono != _dono || antes != _mudancas) return; // a pessoa mexeu enquanto buscava
      state = AsyncData(v);
      await _gravar(v);
    } catch (_) {/* sem internet: segue com a cópia */}
  }

  /// Mostra na hora. Se o servidor recusar, volta como estava e avisa quem chamou.
  Future<void> mudar(T novo, Future<void> Function() envio) async {
    final antes = state.valueOrNull ?? vazio;
    final vez = ++_mudancas;
    state = AsyncData(novo);
    try {
      await envio();
      await _gravar(novo);
    } catch (_) {
      if (vez == _mudancas) state = AsyncData(antes);
      rethrow;
    }
  }
}

class Casa {
  const Casa(this.json);
  final Mapa json;
  Map<String, dynamic> get _d => (json['despensa'] as Map?)?.cast<String, dynamic>() ?? const {};

  /// true, false ou null quando ninguém contou ainda.
  bool? tem(String k) => (_d[k] as Map?)?['tem'] as bool?;
  bool duvida(String k) => (_d[k] as Map?)?['duvida'] == true;
  Set<String> get itens => {for (final k in _d.keys) if (tem(k) == true) k};
  List<String> get faltando => [for (final k in _d.keys) if (tem(k) == false) k];
  List<Mapa> _l(String k) => [for (final x in (json[k] as List?) ?? const []) (x as Map).cast<String, dynamic>()];
  List<Mapa> get mesa => _l('mesa');
  List<Mapa> get moradores => _l('moradores');
  List<Mapa> get restricoes => _l('restricoes');
}

class CasaNotifier extends GuardadoNotifier<Casa> {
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

  Future<void> marcar(Map<String, bool> itens) {
    final c = state.valueOrNull ?? vazio, em = chaveDia(DateTime.now());
    return mudar(
        Casa({...c.json, 'despensa': {...c._d, for (final e in itens.entries) e.key: {'tem': e.value, 'em': em, 'origem': 'marcado', 'duvida': false}}}),
        () => api.marcarDespensa(itens));
  }

  Future<void> responder(String id) {
    final c = state.valueOrNull ?? vazio;
    return mudar(Casa({...c.json, 'mesa': [for (final m in c.mesa) if (m['id'] != id) m]}), () => api.responderMesa(id));
  }
}

final casaProvider = AsyncNotifierProvider<CasaNotifier, Casa>(CasaNotifier.new);

class ReceitasNotifier extends GuardadoNotifier<List<Mapa>> {
  @override
  String get nome => 'receitas';
  @override
  List<Mapa> get vazio => const [];
  @override
  List<Mapa> ler(Object json) => [for (final r in json as List) (r as Map).cast<String, dynamic>()];
  @override
  Object escrever(List<Mapa> v) => v;
  @override
  Future<Object> buscar() => api.receitas();

  Future<void> guardar(String chave, Mapa r) => mudar(
      [for (final x in state.valueOrNull ?? vazio) if (x['chave'] != chave) x, {...r, 'chave': chave}]..sort((a, b) => '${a['nome']}'.compareTo('${b['nome']}')),
      () => api.guardarReceita(chave, {for (final e in r.entries) if (_campos.contains(e.key)) e.key: e.value}));
  static const _campos = {'nome', 'ingredientes', 'modo', 'momentos', 'serve', 'minutos', 'nota', 'por', 'feita'};

  Future<void> apagar(String chave) =>
      mudar([for (final x in state.valueOrNull ?? vazio) if (x['chave'] != chave) x], () => api.apagarReceita(chave));
}

final receitasProvider = AsyncNotifierProvider<ReceitasNotifier, List<Mapa>>(ReceitasNotifier.new);

/// As receitas da família, já entendidas pelo app.
final cadernoProvider = Provider<List<Receita>>((ref) => [for (final r in ref.watch(receitasProvider).valueOrNull ?? const <Mapa>[]) receitaDaCasa(r)]);

class ExamesNotifier extends GuardadoNotifier<List<Exame>> {
  @override
  String get nome => 'exames';
  @override
  List<Exame> get vazio => const [];
  @override
  List<Exame> ler(Object json) => [for (final e in json as List) Exame.deJson(e as Map)].whereType<Exame>().toList();
  @override
  Object escrever(List<Exame> v) => [for (final e in v) _json(e)];
  @override
  Future<Object> buscar() => api.exames();
  static Mapa _json(Exame e) => {'data': chaveDia(e.data), 'itens': {for (final i in e.itens.entries) i.key: i.value.json}};

  Future<void> guardar(Exame e) =>
      mudar([for (final x in state.valueOrNull ?? vazio) if (chaveDia(x.data) != chaveDia(e.data)) x, e], () => api.guardarExame(_json(e)));

  Future<void> apagar(Exame e) =>
      mudar([for (final x in state.valueOrNull ?? vazio) if (chaveDia(x.data) != chaveDia(e.data)) x], () => api.apagarExame(chaveDia(e.data)));
}

final examesProvider = AsyncNotifierProvider<ExamesNotifier, List<Exame>>(ExamesNotifier.new);
