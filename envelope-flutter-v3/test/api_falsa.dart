import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/core/services/api_service.dart' show ApiException;
import 'package:nosso_bolso_v3/core/services/cuidar_api_service.dart';

/// Servidor de mentira: guarda o que o app mandou.
class ApiFalsa implements CuidarApi {
  ApiFalsa({this.p = const {}, this.d = const []});
  Map<String, dynamic> p;
  List<Map<String, dynamic>> d;
  final chamadas = <(String, Object?)>[];
  bool semInternet = false;
  ApiException? recusa;

  void _ir(String nome, [Object? o]) {
    if (semInternet) throw Exception('sem internet');
    if (recusa != null) throw recusa!;
    chamadas.add((nome, o));
  }

  List<String> get nomes => [for (final c in chamadas) c.$1];
  Object? ultima(String n) => chamadas.lastWhere((c) => c.$1 == n).$2;

  @override
  Future<Map<String, dynamic>> perfil() async => semInternet ? throw Exception('sem internet') : {...p};
  @override
  Future<List<Map<String, dynamic>>> dias(String de, String ate) async => [...d];
  @override
  Future<void> guardarPerfil(Map<String, dynamic> s) async => _ir('perfil', s);
  @override
  Future<void> guardarDia(String data, Map<String, dynamic> c) async {
    _ir('dia', (data, c));
    d = [...d, {'data': data, ...c}];
  }

  Map<String, dynamic> casaTem = {'despensa': {}, 'mesa': [], 'moradores': [], 'restricoes': []};
  List<Map<String, dynamic>> exs = [], recs = [];
  Map<String, dynamic> foto = {'leu': false};
  String produto = '';
  @override
  Future<Map<String, dynamic>> casa() async => {...casaTem};
  @override
  Future<void> marcarAlimentos(Map<String, Map<String, dynamic>> p) async => _ir('alimentos', p);
  @override
  Future<void> avisarRestricao(List<String> e) async => _ir('restricao', e);
  @override
  Future<void> convidarMesa(Map<String, dynamic> c) async => _ir('mesa', c);
  @override
  Future<void> responderMesa(String id) async => _ir('responder', id);
  @override
  Future<List<Map<String, dynamic>>> exames() async => [...exs];
  @override
  Future<void> guardarExame(Map<String, dynamic> e) async => _ir('exame', e);
  @override
  Future<void> apagarExame(String data) async => _ir('apagarExame', data);
  @override
  Future<List<Map<String, dynamic>>> receitas() async => [...recs];
  @override
  Future<void> guardarReceita(String k, Map<String, dynamic> r) async => _ir('receita', (k, r));
  @override
  Future<void> apagarReceita(String k) async => _ir('apagarReceita', k);
  @override
  Future<void> guardarPeso(Map<String, dynamic> p) async => _ir('peso', p);
  @override
  Future<void> apagarMeusDados() async => _ir('apagarTudo');
  @override
  Future<Map<String, dynamic>> lerFoto(String oque, List<int> f, String tipo) async {
    _ir('ler', (oque, tipo));
    return foto;
  }

  Map<String, dynamic> texto = {'leu': false, 'itens': []};
  @override
  Future<Map<String, dynamic>> lerTexto(String t) async {
    _ir('texto', t);
    return texto;
  }

  @override
  Future<String> nomeDoProduto(String c, String familia) async => produto;

  List<Map<String, dynamic>> sonhosTem = [];
  Map<String, dynamic> extraTem = {};
  @override
  Future<List<Map<String, dynamic>>> sonhos() async => [...sonhosTem];
  @override
  Future<void> guardarSonho(String k, Map<String, dynamic> s) async => _ir('sonho', (k, s));
  @override
  Future<void> apagarSonho(String k) async => _ir('apagarSonho', k);
  @override
  Future<Map<String, dynamic>> extra() async => {...extraTem};
  @override
  Future<List<int>> arquivoExtra(String nome) async => const [1, 2, 3];

  Map<String, dynamic> recadosTem = {'eu': '', 'estados': [], 'recados': [], 'moradores': [{'id': 'u2', 'nome': 'Bia'}, {'id': 'u3', 'nome': 'Caio'}]};
  List<Map<String, dynamic>> muralTem = [];
  List<int> fotoTem = const [];
  @override
  Future<Map<String, dynamic>> recados() async => {...recadosTem};
  @override
  Future<void> mandarRecado(String tipo, {List<String>? para, Map<String, dynamic> dados = const {}}) async => _ir('recado', (tipo, para, dados));
  @override
  Future<void> recadoVisto(String id) async {
    _ir('visto', id);
    recadosTem = {...recadosTem, 'recados': [for (final r in recadosTem['recados'] as List) if ((r as Map)['id'] != id) r]};
  }

  @override
  Future<void> mudarEstado(String e) async {
    _ir('estado', e);
    recadosTem = {...recadosTem, 'eu': e};
  }

  @override
  Future<List<Map<String, dynamic>>> mural() async => [...muralTem];
  @override
  Future<void> porNoMural(String k, Map<String, dynamic> p) async {
    _ir('mural', (k, p));
    muralTem = [{'chave': k, 'nome': 'Teste', 'desafio': p['desafio'], 'texto': p['texto'], 'foto': p['foto'] != null, 'em': DateTime.now().toUtc().toIso8601String(), 'meu': true, 'carinho': null, 'carinhos': <dynamic>[]}, ...muralTem];
  }

  @override
  Future<void> tirarDoMural(String k) async {
    _ir('tirarDoMural', k);
    muralTem = [for (final p in muralTem) if (p['chave'] != k) p];
  }

  @override
  Future<void> carinho(String k, int? f) async => _ir('carinho', (k, f));
  @override
  Future<List<int>> fotoDoMural(String k) async => fotoTem;

  Map<String, dynamic> familia = {'somados': 0, 'meta': 0, 'hoje': [], 'participo': false, 'encontro': null};
  List<Map<String, dynamic>> antigos = [];
  @override
  Future<Map<String, dynamic>> familiaCuidando() async => {...familia};
  Map<String, dynamic> afazeresTem = {};
  @override
  Future<Map<String, dynamic>> afazeres() async => semInternet ? throw Exception('sem internet') : {...afazeresTem};
  @override
  Future<void> guardarAfazeres(List<Map<String, dynamic>> l) async => _ir('afazeres', l);
  @override
  Future<void> mudarAfazer(String k, Map<String, dynamic> e) async => _ir('afazer', (k, e));
  @override
  Future<void> responderAfazer(String k, bool? sim) async => _ir('respostaAfazer', (k, sim));
  @override
  Future<Map<String, dynamic>> reuniao() async => {...reuniaoTem};
  Map<String, dynamic> reuniaoTem = {};
  @override
  Future<void> mudarReuniao(String metodo, String caminho, [Map<String, dynamic>? corpo]) async => _ir('reuniao', (metodo, caminho, corpo));
  @override
  Future<List<Map<String, dynamic>>> treinosAntigos(String m) async => [...antigos];
  @override
  Future<void> mandarForca() async => _ir('forca');
  @override
  Future<Map<String, dynamic>> forcas() async => {'de': ['Pessoa'], 'mandei': nomes.contains('forca')};
  @override
  Future<Map<String, dynamic>> comecarJejum(DateTime i, num meta) async {
    _ir('comecar', (i, meta));
    return {'id': 'novo', 'iniciado_em': i.toUtc().toIso8601String(), 'meta_horas': meta, 'status': 'em_andamento'};
  }

  @override
  Future<void> mudarInicio(String id, DateTime i) async => _ir('inicio', (id, i));
  @override
  Future<void> mudarMeta(String id, num m) async => _ir('meta', (id, m));
  @override
  Future<void> encerrarJejum(String id, DateTime i, DateTime f, {required bool chegou, String? como}) async => _ir('encerrar', (id, chegou, como));
  @override
  Future<void> guardarJejum(DateTime i, DateTime f, num? meta, {String? id}) async => _ir('guardar', (i, f, id));
  @override
  Future<void> descartarJejum(String id) async => _ir('descartar', id);
}
