import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../cuidar/horarios.dart';
import '../services/api_service.dart' show ApiException;
import '../services/cuidar_api_service.dart';
import 'usuarios_provider.dart';

typedef Mapa = Map<String, dynamic>;

/// O que a pessoa guarda sobre si: respostas, preferências e os dias.
class EstadoCuidar {
  const EstadoCuidar({this.perfil = const {}, this.dias = const {}, this.lido = false});
  final Mapa perfil;
  final Map<String, Mapa> dias;

  /// O servidor já respondeu alguma vez (agora ou numa abertura anterior).
  final bool lido;

  Mapa secao(String nome) => (perfil[nome] as Map?)?.cast<String, dynamic>() ?? const {};
  Mapa dia(DateTime d) => dias[chaveDia(d)] ?? const {};
}

/// Mostra na hora e grava por trás. Sem internet, a mudança fica numa fila no
/// celular e segue sozinha na próxima vez.
class CuidarNotifier extends AsyncNotifier<EstadoCuidar> {
  static const diasLidos = 90;
  late CuidarApi _api;
  String _dono = '';
  Mapa _filaPerfil = {};
  Map<String, Mapa> _filaDias = {};
  Future<void>? _enviando;

  String get _chave => 'cuidar_v1_$_dono';

  @override
  Future<EstadoCuidar> build() async {
    _api = ref.watch(cuidarApiProvider);
    final dono = ref.watch(perfilUsuarioLogadoProvider.select((p) => p.valueOrNull?['id'] as String?)) ?? '';
    _dono = dono;
    _filaPerfil = {};
    _filaDias = {};
    if (dono.isEmpty) return const EstadoCuidar();
    final guardado = await _lerCelular();
    if (guardado.lido) {
      Future.microtask(() => _reler(dono));
      return guardado;
    }
    return _buscar(guardado);
  }

  Future<void> _reler(String dono) async {
    try {
      final novo = await _buscar(state.valueOrNull ?? const EstadoCuidar());
      if (dono == _dono) state = AsyncData(novo);
    } catch (_) {/* segue com o que está no celular */}
  }

  Future<void> atualizar() => _reler(_dono);

  Future<EstadoCuidar> _buscar(EstadoCuidar base) async {
    await _enviar();
    final hoje = DateTime.now();
    final r = await Future.wait([
      _api.perfil(),
      _api.dias(chaveDia(somaDias(hoje, -diasLidos)), chaveDia(somaDias(hoje, 1))),
    ]);
    // O que ainda está na fila é mais novo que o servidor.
    final dias = {for (final d in r[1] as List<Mapa>) d['data'] as String: d};
    _filaDias.forEach((k, v) => dias[k] = {...?dias[k], ...v});
    final e = EstadoCuidar(perfil: {...r[0] as Mapa, ..._filaPerfil}, dias: dias, lido: true);
    await _gravarCelular(e);
    return e;
  }

  Future<EstadoCuidar> _lerCelular() async {
    try {
      final m = jsonDecode((await SharedPreferences.getInstance()).getString(_chave) ?? '{}') as Map;
      Map<String, Mapa> dias(Object? v) => {for (final e in ((v as Map?) ?? {}).entries) '${e.key}': (e.value as Map).cast<String, dynamic>()};
      _filaPerfil = ((m['fila_perfil'] as Map?) ?? {}).cast<String, dynamic>();
      _filaDias = dias(m['fila_dias']);
      return EstadoCuidar(perfil: ((m['perfil'] as Map?) ?? {}).cast<String, dynamic>(), dias: dias(m['dias']), lido: m['lido'] == true);
    } catch (_) {
      return const EstadoCuidar();
    }
  }

  Future<void> _gravarCelular(EstadoCuidar e) async => (await SharedPreferences.getInstance()).setString(_chave,
      jsonEncode({'perfil': e.perfil, 'dias': e.dias, 'lido': e.lido, 'fila_perfil': _filaPerfil, 'fila_dias': _filaDias}));

  /// Troca só os campos enviados desta seção.
  Future<void> guardarSecao(String nome, Mapa campos) async {
    final e = state.valueOrNull ?? const EstadoCuidar();
    final secao = {...e.secao(nome), ...campos};
    _filaPerfil = {..._filaPerfil, nome: secao};
    await _aplicar(EstadoCuidar(perfil: {...e.perfil, nome: secao}, dias: e.dias, lido: e.lido));
  }

  /// Avisa o celular que hoje já tem refeição (o app liga isto ao abrir).
  static void Function()? aoRegistrarHoje;

  Future<void> guardarDia(DateTime data, Mapa campos) async {
    if ((campos['refeicoes'] as List?)?.isNotEmpty == true && chaveDia(data) == chaveDia(DateTime.now())) aoRegistrarHoje?.call();
    final e = state.valueOrNull ?? const EstadoCuidar(), k = chaveDia(data);
    _filaDias = {..._filaDias, k: {...?_filaDias[k], ...campos}};
    await _aplicar(EstadoCuidar(perfil: e.perfil, dias: {...e.dias, k: {...?e.dias[k], ...campos}}, lido: e.lido));
  }

  Future<void> _aplicar(EstadoCuidar e) async {
    state = AsyncData(e);
    await _gravarCelular(e);
    await _enviar();
  }

  /// Um envio por vez; o que mudar no meio do caminho vai na volta seguinte.
  Future<void> _enviar() => _enviando ??= _esvaziarFila().whenComplete(() => _enviando = null);

  Future<void> _esvaziarFila() async {
    final dono = _dono;
    while (dono == _dono && (_filaPerfil.isNotEmpty || _filaDias.isNotEmpty)) {
      final perfil = _filaPerfil, dias = _filaDias;
      try {
        if (perfil.isNotEmpty) await _tentar(() => _api.guardarPerfil(perfil));
        if (dono != _dono) return;
        _filaPerfil = {for (final e in _filaPerfil.entries) if (!identical(e.value, perfil[e.key])) e.key: e.value};
        for (final d in dias.entries) {
          await _tentar(() => _api.guardarDia(d.key, d.value));
          if (dono != _dono) return;
          if (identical(_filaDias[d.key], d.value)) _filaDias = {..._filaDias}..remove(d.key);
        }
        final e = state.valueOrNull;
        if (e != null) await _gravarCelular(e);
      } catch (_) {
        return; // sem internet: fica na fila
      }
    }
  }

  /// Recusa do servidor (422) nunca vai dar certo: sai da fila.
  Future<void> _tentar(Future<void> Function() f) async {
    try {
      await f();
    } on ApiException catch (e) {
      if (e.statusCode != 422) rethrow;
    }
  }
}

final cuidarProvider = AsyncNotifierProvider<CuidarNotifier, EstadoCuidar>(CuidarNotifier.new);

/// O estado atual, vazio enquanto carrega.
final estadoCuidarProvider = Provider<EstadoCuidar>((ref) => ref.watch(cuidarProvider).valueOrNull ?? const EstadoCuidar());

/// Força da família: quem mandou hoje e se eu já mandei.
final forcasProvider = FutureProvider.autoDispose<Mapa>((ref) => ref.watch(cuidarApiProvider).forcas());
