import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';

/// Endereço do arquivo que diz qual é a versão mais nova do app (vai junto
/// com o APK em cada Release do GitHub; "latest" aponta sempre para a última):
/// {"build": 2, "versao": "3.0.1", "url": "<link do APK>", "novidades": "..."}
/// A cada APK novo: sobe o build no pubspec.yaml e publica um Release novo.
const kVersaoAppUrl = 'https://github.com/mariaclbraganca/nosso-bolso/releases/latest/download/versao.json';

class VersaoNova {
  const VersaoNova({required this.versao, required this.url, this.novidades});
  final String versao;
  final String url;
  final String? novidades;
}

/// Compara o build instalado com o publicado. Null quando está em dia, na web
/// ou se não deu para conferir (sem internet não incomoda ninguém).
Future<VersaoNova?> conferirVersaoNova() async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return null;
  try {
    final r = await http.get(Uri.parse(kVersaoAppUrl)).timeout(const Duration(seconds: 15));
    if (r.statusCode != 200) return null;
    final j = jsonDecode(r.body) as Map<String, dynamic>;
    final publicado = (j['build'] as num?)?.toInt() ?? 0;
    final instalado = int.tryParse((await PackageInfo.fromPlatform()).buildNumber) ?? 0;
    final url = j['url'] as String?;
    if (publicado <= instalado || url == null || url.isEmpty) return null;
    return VersaoNova(versao: '${j['versao'] ?? publicado}', url: url, novidades: j['novidades'] as String?);
  } catch (e) {
    debugPrint('[VersaoApp] $e');
    return null;
  }
}
