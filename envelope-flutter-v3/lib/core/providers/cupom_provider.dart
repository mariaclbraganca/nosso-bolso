import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_service.dart' show ApiException;
import '../services/aparelho_cuidar.dart';
import '../services/cuidar_api_service.dart';
import 'cuidar_provider.dart' show Mapa;
import 'usuarios_provider.dart';

enum EstadoCupom { nada, lendo, pronto, vazio, caiu }

/// O cupom que está sendo lido ou conferido. A foto e a lista ficam no celular
/// até a pessoa guardar: dá para sair e voltar depois.
class Cupom {
  const Cupom(this.estado, {this.foto, this.itens = const [], this.fora = const [], this.cortado = false});
  final EstadoCupom estado;
  final String? foto;

  /// {linha, chave, nome, grupo, quanto, novo, certo, on, visto}
  final List<Mapa> itens;
  final List<String> fora;
  final bool cortado;

  Mapa get json => {'estado': estado.name, 'foto': foto, 'itens': itens, 'fora': fora, 'cortado': cortado};
}

class CupomNotifier extends Notifier<Cupom> {
  String _chave = '';
  int _vez = 0;

  @override
  Cupom build() {
    final dono = ref.watch(perfilUsuarioLogadoProvider.select((p) => p.valueOrNull?['id'] as String?)) ?? '';
    _chave = 'cuidar_cupom_v1_$dono';
    if (dono.isNotEmpty) _ler(_chave);
    return const Cupom(EstadoCupom.nada);
  }

  Future<void> _ler(String chave) async {
    try {
      final t = (await SharedPreferences.getInstance()).getString(chave);
      if (t == null || chave != _chave || state.estado != EstadoCupom.nada) return;
      final j = jsonDecode(t) as Map, e = EstadoCupom.values.byName('${j['estado']}');
      // o app fechou no meio da leitura: a foto está guardada, é só tentar de novo
      state = Cupom(e == EstadoCupom.lendo ? EstadoCupom.caiu : e, foto: j['foto'] as String?, itens: [for (final x in j['itens'] as List) (x as Map).cast<String, dynamic>()],
          fora: [for (final x in j['fora'] as List) '$x'], cortado: j['cortado'] == true);
    } catch (_) {/* cópia estragada: esquece */}
  }

  void _por(Cupom c) {
    state = c;
    final chave = _chave, texto = jsonEncode(c.json);
    SharedPreferences.getInstance().then((p) => p.setString(chave, texto)).ignore();
  }

  /// Lê a foto nova; com [resto], junta ao que já tinha sido lido.
  Future<void> ler(String foto, {bool resto = false}) async {
    final aparelho = ref.read(aparelhoProvider);
    var guardada = foto;
    try {
      guardada = await aparelho.guardarFoto(foto);
      await aparelho.apagar(foto);
    } catch (_) {/* sem espaço: usa a temporária */}
    final antes = resto ? state : const Cupom(EstadoCupom.nada);
    if (state.foto != null && state.foto != guardada) aparelho.apagar(state.foto);
    return _tentar(guardada, antes);
  }

  Future<void> deNovo() async => state.foto == null ? null : _tentar(state.foto!, state);

  Future<void> _tentar(String foto, Cupom antes) async {
    final vez = ++_vez, api = ref.read(cuidarApiProvider), aparelho = ref.read(aparelhoProvider);
    _por(Cupom(EstadoCupom.lendo, foto: foto, itens: antes.itens, fora: antes.fora));
    Mapa? r;
    // A segunda tentativa resolve a maior parte das quedas passageiras.
    for (var i = 0; i < 2 && r == null; i++) {
      try {
        final x = await api.lerFoto('cupom', await aparelho.ler(foto), tipoDaFoto(foto));
        if (x['leu'] == true) r = x;
      } on ApiException catch (e) {
        if (e.statusCode == 422) break;
      } catch (_) {/* sem internet */}
      if (vez != _vez) return;
    }
    if (r == null) return _por(Cupom(EstadoCupom.caiu, foto: foto, itens: antes.itens, fora: antes.fora));
    final ja = {for (final x in antes.itens) x['chave']};
    final itens = [...antes.itens, for (final x in (r['itens'] as List?) ?? const []) if (!ja.contains((x as Map)['chave'])) {...x.cast<String, dynamic>(), 'on': true, 'visto': false}];
    if (itens.isEmpty) return _por(Cupom(EstadoCupom.vazio, foto: foto));
    await aparelho.apagar(foto);
    _por(Cupom(EstadoCupom.pronto, itens: itens, fora: {...antes.fora, for (final x in (r['fora'] as List?) ?? const []) '$x'}.toList(), cortado: r['cortado'] == true));
  }

  void mudar(int i, Mapa campos) =>
      _por(Cupom(state.estado, foto: state.foto, itens: [for (final (k, x) in state.itens.indexed) k == i ? {...x, ...campos} : x], fora: state.fora, cortado: state.cortado));

  void limpar() {
    _vez++;
    if (state.foto != null) ref.read(aparelhoProvider).apagar(state.foto);
    _por(const Cupom(EstadoCupom.nada));
  }
}

final cupomProvider = NotifierProvider<CupomNotifier, Cupom>(CupomNotifier.new);
