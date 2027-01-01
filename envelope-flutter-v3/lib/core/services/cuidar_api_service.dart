import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'api_service.dart';

/// Conversa com o servidor sobre o módulo Cuidar. Tudo aqui é do dono do
/// login: não existe parâmetro para pedir os dados de outra pessoa.
class CuidarApi {
  const CuidarApi();
  static const _espera = Duration(seconds: 70); // o servidor gratuito demora a acordar

  /// Sonhos da família e a parte que só existe para quem foi liberado.
  Future<List<Map<String, dynamic>>> sonhos() async => _lista(await _pedir('GET', '/cuidar/sonhos'));
  Future<void> guardarSonho(String chave, Map<String, dynamic> s) => _pedir('PUT', '/cuidar/sonhos/$chave', s);
  Future<void> apagarSonho(String chave) => _pedir('DELETE', '/cuidar/sonhos/$chave');
  Future<Map<String, dynamic>> extra() async => _mapa(await _pedir('GET', '/cuidar/extra'));
  Future<List<int>> arquivoExtra(String nome) => _bytes('/cuidar/extra/arquivo/$nome');
  Future<List<int>> _bytes(String caminho) async {
    final r = await http.get(Uri.parse('${ApiService.baseUrl}/api/v1$caminho'), headers: ApiService.authHeaders()).timeout(_espera);
    if (r.statusCode != 200) throw ApiException('Não consegui abrir agora (${r.statusCode}).', r.statusCode);
    return r.bodyBytes;
  }

  Future<dynamic> _pedir(String metodo, String caminho, [Object? corpo]) async {
    final p = http.Request(metodo, Uri.parse('${ApiService.baseUrl}/api/v1$caminho'))
      ..headers.addAll(ApiService.authHeaders(json: corpo != null));
    if (corpo != null) p.body = jsonEncode(corpo);
    final r = await http.Response.fromStream(await p.send().timeout(_espera));
    final texto = utf8.decode(r.bodyBytes);
    if (r.statusCode >= 200 && r.statusCode < 300) return texto.isEmpty ? null : jsonDecode(texto);
    String detalhe = 'Não consegui falar com o servidor (${r.statusCode}).';
    try {
      final d = (jsonDecode(texto) as Map)['detail'];
      if (d is String) detalhe = d;
    } catch (_) {/* resposta sem JSON */}
    throw ApiException(detalhe, r.statusCode);
  }

  Future<Map<String, dynamic>> perfil() async => (await _pedir('GET', '/cuidar/perfil') as Map).cast<String, dynamic>();
  Future<void> guardarPerfil(Map<String, dynamic> secoes) => _pedir('PATCH', '/cuidar/perfil', secoes);

  Future<List<Map<String, dynamic>>> dias(String de, String ate) async =>
      [for (final d in await _pedir('GET', '/cuidar/dias?de=$de&ate=$ate') as List) (d as Map).cast<String, dynamic>()];
  Future<void> guardarDia(String data, Map<String, dynamic> campos) => _pedir('PATCH', '/cuidar/dias/$data', campos);

  Future<void> mandarForca() => _pedir('POST', '/cuidar/forca');
  Future<Map<String, dynamic>> forcas() async => (await _pedir('GET', '/cuidar/forca') as Map).cast<String, dynamic>();

  /// O texto do que a pessoa comeu, separado em comidas com nome e calorias.
  Future<Map<String, dynamic>> lerTexto(String texto) async => _mapa(await _pedir('POST', '/cuidar/ler/texto', {'texto': texto}));

  // ── Casa: despensa, mesa e avisos ────────────────────────────────────
  static Map<String, dynamic> _mapa(Object? r) => (r as Map).cast<String, dynamic>();
  static List<Map<String, dynamic>> _lista(Object? r) => [for (final x in r as List) (x as Map).cast<String, dynamic>()];

  Future<Map<String, dynamic>> casa() async => _mapa(await _pedir('GET', '/cuidar/casa'));
  /// {batata: {tem: true, quanto: 2000}, cafe: {tem: false}}
  Future<void> marcarAlimentos(Map<String, Map<String, dynamic>> pedido) => _pedir('PATCH', '/cuidar/casa/alimentos', pedido);
  Future<void> avisarRestricao(List<String> evita) => _pedir('PUT', '/cuidar/casa/restricao', {'evita': evita});
  Future<void> convidarMesa(Map<String, dynamic> convite) => _pedir('POST', '/cuidar/casa/mesa', convite);
  Future<void> responderMesa(String id) => _pedir('DELETE', '/cuidar/casa/mesa/$id');

  // ── Exames e receitas ────────────────────────────────────────────────
  Future<List<Map<String, dynamic>>> exames() async => _lista(await _pedir('GET', '/cuidar/exames'));
  Future<void> guardarExame(Map<String, dynamic> e) => _pedir('PUT', '/cuidar/exames', e);
  Future<void> apagarExame(String data) => _pedir('DELETE', '/cuidar/exames/$data');
  Future<List<Map<String, dynamic>>> receitas() async => _lista(await _pedir('GET', '/cuidar/receitas'));
  Future<void> guardarReceita(String chave, Map<String, dynamic> r) => _pedir('PUT', '/cuidar/receitas/$chave', r);
  Future<void> apagarReceita(String chave) => _pedir('DELETE', '/cuidar/receitas/$chave');
  Future<void> guardarPeso(Map<String, dynamic> p) => _pedir('POST', '/saude/peso', p);
  Future<Map<String, dynamic>> familiaCuidando() async => _mapa(await _pedir('GET', '/cuidar/familia'));

  /// A reunião de domingo. [caminho]: '', '/mostrar', '/combinados/x', '/semanas/x'.
  Future<Map<String, dynamic>> reuniao() async => _mapa(await _pedir('GET', '/cuidar/reuniao'));
  Future<void> mudarReuniao(String metodo, String caminho, [Map<String, dynamic>? corpo]) => _pedir(metodo, '/cuidar/reuniao$caminho', corpo);

  /// Afazeres: os meus e os que divido com a casa.
  Future<Map<String, dynamic>> afazeres() async => _mapa(await _pedir('GET', '/cuidar/afazeres'));
  Future<void> guardarAfazeres(List<Map<String, dynamic>> itens) => _pedir('PUT', '/cuidar/afazeres', {'itens': itens});
  Future<void> mudarAfazer(String chave, Map<String, dynamic> estado) => _pedir('PATCH', '/cuidar/afazeres/$chave', estado);
  Future<void> responderAfazer(String chave, bool? sim) => _pedir('PUT', '/cuidar/afazeres/$chave/resposta', {'sim': sim});

  /// Recados curtos para a casa, o que cada um mostra agora e o mural.
  Future<Map<String, dynamic>> recados() async => _mapa(await _pedir('GET', '/cuidar/recados'));
  Future<void> mandarRecado(String tipo, {List<String>? para, Map<String, dynamic> dados = const {}}) => _pedir('POST', '/cuidar/recados', {'tipo': tipo, 'para': para, 'dados': dados});
  Future<void> recadoVisto(String id) => _pedir('DELETE', '/cuidar/recados/$id');
  Future<void> mudarEstado(String estado) => _pedir('PUT', '/cuidar/recados/estado', {'estado': estado});
  Future<List<Map<String, dynamic>>> mural() async => _lista(await _pedir('GET', '/cuidar/mural'));
  Future<void> porNoMural(String chave, Map<String, dynamic> p) => _pedir('PUT', '/cuidar/mural/$chave', p);
  Future<void> tirarDoMural(String chave) => _pedir('DELETE', '/cuidar/mural/$chave');
  Future<void> carinho(String chave, int? frase) => _pedir('PUT', '/cuidar/mural/$chave/carinho', {'f': frase});
  Future<List<int>> fotoDoMural(String chave) => _bytes('/cuidar/mural/$chave/foto');

  /// O que o módulo antigo de exercícios registrou.
  Future<List<Map<String, dynamic>>> treinosAntigos(String membroId) async =>
      _lista(_mapa(await _pedir('GET', '/saude/exercicio/historico?membro_id=$membroId&dias=60'))['historico']);
  Future<void> apagarMeusDados() => _pedir('DELETE', '/cuidar/meus-dados');

  /// [oque]: prato, cupom ou receita. {'leu': false} quando a IA não conseguiu.
  Future<Map<String, dynamic>> lerFoto(String oque, List<int> foto, String tipo) async =>
      _mapa(await _pedir('POST', '/cuidar/ler/$oque', {'imagem': base64Encode(foto), 'tipo': tipo}));
  Future<String> nomeDoProduto(String codigo, String familiaId) async =>
      '${_mapa(await _pedir('GET', '/saude/produto/$codigo?familia_id=$familiaId'))['nome'] ?? ''}';

  // ── Jejum ────────────────────────────────────────────────────────────
  static const _j = '/saude/jejum';
  static String _utc(DateTime d) => d.toUtc().toIso8601String();

  Future<Map<String, dynamic>> comecarJejum(DateTime inicio, num meta) async => (await _pedir('POST', '$_j/iniciar', {
        'usuario_id': null, 'familia_id': null, 'iniciado_em': _utc(inicio), 'meta_horas': meta,
      }) as Map).cast<String, dynamic>();

  Future<void> mudarInicio(String id, DateTime inicio) =>
      _pedir('POST', '$_j/ajustar-inicio/$id', {'iniciado_em': _utc(inicio)});
  Future<void> mudarMeta(String id, num meta) => _pedir('PUT', '$_j/registro/$id/meta', {'meta_horas': meta});

  Future<void> encerrarJejum(String id, DateTime ini, DateTime fim, {required bool chegou, String? como}) =>
      _pedir('POST', '$_j/finalizar/$id', {
        'status': chegou ? 'completo' : 'interrompido',
        'iniciado_em': _utc(ini), 'finalizado_em': _utc(fim), if (como != null) 'sentimento': como,
      });

  /// Dia esquecido (sem [id]) ou correção de um dia já guardado.
  Future<void> guardarJejum(DateTime ini, DateTime fim, num? meta, {String? id}) => _pedir(
      id == null ? 'POST' : 'PUT', '$_j/registro${id == null ? '' : '/$id'}',
      {'iniciado_em': _utc(ini), 'finalizado_em': _utc(fim), 'meta_horas': meta});

  Future<void> descartarJejum(String id) => _pedir('DELETE', '$_j/registro/$id');
}

final cuidarApiProvider = Provider<CuidarApi>((_) => const CuidarApi());
