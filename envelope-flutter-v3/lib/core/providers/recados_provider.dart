import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/cuidar_api_service.dart';
import '../services/sino_familia.dart';
import 'ref_firme.dart';
import 'usuarios_provider.dart';

typedef Recado = ({String id, String tipo, String nome, Map<String, dynamic> dados});

/// O que a casa me contou, quem está trabalhando ou descansando e o meu estado.
class DaCasa {
  const DaCasa({this.eu = '', this.estados = const [], this.recados = const [], this.moradores = const {}});
  factory DaCasa.ler(Map<String, dynamic> m) => DaCasa(
        eu: '${m['eu'] ?? ''}',
        estados: [for (final e in (m['estados'] as List?) ?? const []) (nome: '${(e as Map)['nome']}', estado: '${e['estado']}')],
        recados: [for (final r in (m['recados'] as List?) ?? const []) (id: '${(r as Map)['id']}', tipo: '${r['tipo']}', nome: '${r['nome']}', dados: ((r['dados'] as Map?) ?? const {}).cast<String, dynamic>())],
        moradores: {for (final p in (m['moradores'] as List?) ?? const []) '${(p as Map)['id']}': '${p['nome']}'},
      );
  final String eu;
  final List<({String nome, String estado})> estados;
  final List<Recado> recados;

  /// Os outros da casa: {id: nome}.
  final Map<String, String> moradores;
}

final recadosProvider = FutureProvider<DaCasa>((ref) async {
  final eu = ref.watch(perfilUsuarioLogadoProvider.select((p) => p.valueOrNull?['id']));
  return eu == null ? const DaCasa() : DaCasa.ler(await ref.watch(cuidarApiProvider).recados());
});

/// O mural da família, do mais novo para o mais antigo.
final muralProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final eu = ref.watch(perfilUsuarioLogadoProvider.select((p) => p.valueOrNull?['id']));
  return eu == null ? const [] : ref.watch(cuidarApiProvider).mural();
});

extension AcoesDaCasa on WidgetRef {
  /// Manda ao servidor, relê e toca o sino dos outros aparelhos.
  Future<void> _casa(Future<void> Function(CuidarApi api) f, ProviderOrFamily reler) async {
    final r = firme;
    await f(r.read(cuidarApiProvider));
    r.invalidate(reler);
    SinoFamilia.gravou();
  }

  Future<void> mandarRecado(String tipo, {List<String>? para, Map<String, dynamic> dados = const {}}) => _casa((a) => a.mandarRecado(tipo, para: para, dados: dados), recadosProvider);
  Future<void> recadoVisto(String id) => _casa((a) => a.recadoVisto(id), recadosProvider);
  Future<void> mudarEstado(String e) => _casa((a) => a.mudarEstado(e), recadosProvider);
  Future<void> porNoMural(String chave, Map<String, dynamic> p) => _casa((a) => a.porNoMural(chave, p), muralProvider);
  Future<void> tirarDoMural(String chave) => _casa((a) => a.tirarDoMural(chave), muralProvider);
  Future<void> mandarCarinho(String chave, int? f) => _casa((a) => a.carinho(chave, f), muralProvider);
}
