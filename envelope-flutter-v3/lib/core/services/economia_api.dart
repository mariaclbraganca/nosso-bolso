import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import '../viver/economia.dart';
import '../viver/meta_gasto.dart';
import 'api_service.dart';

/// Preços dos cupons e meta de gasto da família.
class EconomiaApi {
  const EconomiaApi();

  Future<Map> _ler(String caminho) async {
    final r = await http.get(Uri.parse('${ApiService.baseUrl}$caminho'), headers: ApiService.authHeaders()).timeout(const Duration(seconds: 70));
    if (r.statusCode != 200) throw ApiException('Não consegui falar com o servidor (${r.statusCode}).', r.statusCode);
    return jsonDecode(utf8.decode(r.bodyBytes)) as Map;
  }

  Future<Precos> precos() async => lerPrecos(await _ler('/api/v1/compras/precos'));
  Future<List> reposicao() async => (await _ler('/api/v1/compras/reposicao'))['produtos'] as List;
  Future<void> marcarProduto(String chave, Map<String, dynamic> marca) => ApiService.put('/api/v1/compras/reposicao/$chave', marca);
  Future<MetaGasto?> meta(String mes) async => MetaGasto.deJson(mes, await _ler('/meta-gasto/$mes'));
  Future<void> guardarMeta(MetaGasto m) => ApiService.put('/meta-gasto/${m.mes}', m.json);
  Future<void> apagarMeta(String mes) => ApiService.delete('/meta-gasto/$mes');
}

final economiaApiProvider = Provider<EconomiaApi>((_) => const EconomiaApi());
