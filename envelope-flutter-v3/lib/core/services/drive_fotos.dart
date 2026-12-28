import 'dart:convert';
import 'dart:typed_data';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import '../cuidar/exercicio/semana_treino.dart' show nomeTipo;

/// Por que a foto não foi para o Google Drive, em palavras simples.
class ErroDrive implements Exception {
  const ErroDrive(this.texto);
  final String texto;
}

const _meses = ['Janeiro', 'Fevereiro', 'Março', 'Abril', 'Maio', 'Junho', 'Julho', 'Agosto', 'Setembro', 'Outubro', 'Novembro', 'Dezembro'];

/// Mês e exercício, lidos do nome do arquivo: "2026-05 Maio" e "Bicicleta".
/// O número na frente deixa os meses em ordem.
(String, String) pastasDaFoto(String nome) {
  final p = RegExp(r'^passeio-(\d{4})-(0[1-9]|1[0-2])-[\d-]*([a-z]*)\.jpg$').firstMatch(nome);
  if (p == null) return ('Sem data', 'Outras fotos');
  return ('${p[1]}-${p[2]} ${_meses[int.parse(p[2]!) - 1]}', nomeTipo[p[3]] ?? 'Outras fotos');
}

/// Guarda fotos na pasta "Nosso Bolso" do Google Drive da própria pessoa.
/// A permissão pedida só alcança o que este aplicativo criou.
class DriveFotos {
  DriveFotos({http.Client? cliente, GoogleSignIn? conta})
      : _http = cliente ?? http.Client(),
        _google = conta ?? GoogleSignIn(scopes: const [permissao]);
  static const permissao = 'https://www.googleapis.com/auth/drive.file', pasta = 'Nosso Bolso';
  static const _api = 'https://www.googleapis.com/drive/v3/files', _envio = 'https://www.googleapis.com/upload/drive/v3/files';
  final http.Client _http;
  final GoogleSignIn _google;

  /// [perguntar] abre a tela do Google; sem ele, só usa o que já foi permitido.
  Future<String> chave({bool perguntar = false}) async {
    try {
      final c = await _google.signInSilently() ?? (perguntar ? await _google.signIn() : null);
      if (c == null) throw const ErroDrive('O Google Drive não foi ligado. A foto fica neste celular.');
      if (perguntar && !await _google.requestScopes(const [permissao])) throw const ErroDrive('Sem a permissão, a foto fica neste celular.');
      final t = (await c.authentication).accessToken;
      if (t == null) throw const ErroDrive('O Google não respondeu. Tente de novo mais tarde.');
      return t;
    } on ErroDrive {
      rethrow;
    } catch (_) {
      throw const ErroDrive('Não consegui falar com o Google agora. A foto fica neste celular.');
    }
  }

  Future<Map<String, dynamic>> _ler(Future<http.Response> pedido) async {
    final http.Response r;
    try {
      r = await pedido.timeout(const Duration(seconds: 60));
    } catch (_) {
      throw const ErroDrive('Sem internet agora. Mando a foto depois.');
    }
    if (r.statusCode == 401) {
      await _google.currentUser?.clearAuthCache();
      throw const ErroDrive('O Google pediu para entrar de novo. Tente mais uma vez.');
    }
    if (r.statusCode == 403) throw ErroDrive(r.body.contains('storageQuota') ? 'O seu Google Drive está cheio. A foto fica neste celular.' : 'O Google Drive ainda não está liberado para o aplicativo. A foto fica neste celular.');
    if (r.statusCode >= 300) throw const ErroDrive('O Google Drive não aceitou a foto agora. Tento de novo depois.');
    return (jsonDecode(r.body) as Map).cast<String, dynamic>();
  }

  /// Acha a pasta pelo nome, dentro de outra se for o caso; cria na primeira vez.
  Future<String> acharPasta(String chave, {String nome = pasta, String? dentro}) async {
    final cab = {'Authorization': 'Bearer $chave'}, onde = dentro == null ? '' : " and '$dentro' in parents";
    final q = "name = '$nome' and mimeType = 'application/vnd.google-apps.folder' and trashed = false$onde";
    final l = (await _ler(_http.get(Uri.parse(_api).replace(queryParameters: {'q': q, 'fields': 'files(id)'}), headers: cab)))['files'] as List? ?? const [];
    if (l.isNotEmpty) return '${(l.first as Map)['id']}';
    final nova = await _ler(_http.post(Uri.parse('$_api?fields=id'),
        headers: {...cab, 'Content-Type': 'application/json'},
        body: jsonEncode({'name': nome, 'mimeType': 'application/vnd.google-apps.folder', if (dentro != null) 'parents': [dentro]})));
    return '${nova['id']}';
  }

  /// As fotos que ficaram soltas na pasta principal, de versões antigas.
  Future<Map<String, String>> soltas(String chave, String pasta) async {
    final q = "'$pasta' in parents and mimeType = 'image/jpeg' and trashed = false";
    final l = (await _ler(_http.get(Uri.parse(_api).replace(queryParameters: {'q': q, 'fields': 'files(id,name)'}), headers: {'Authorization': 'Bearer $chave'})))['files'] as List? ?? const [];
    return {for (final f in l.cast<Map>()) '${f['id']}': '${f['name']}'};
  }

  Future<void> mudarDePasta(String chave, String foto, {required String de, required String para}) =>
      _ler(_http.patch(Uri.parse('$_api/$foto').replace(queryParameters: {'addParents': para, 'removeParents': de, 'fields': 'id'}), headers: {'Authorization': 'Bearer $chave', 'Content-Type': 'application/json'}, body: '{}'));

  /// Só termina bem quando o Drive confirma que guardou.
  Future<String> mandar(String chave, String pasta, String nome, Uint8List foto) async {
    const corte = 'nosso-bolso-foto';
    final corpo = BytesBuilder()
      ..add(utf8.encode('--$corte\r\nContent-Type: application/json; charset=UTF-8\r\n\r\n${jsonEncode({'name': nome, 'parents': [pasta]})}\r\n--$corte\r\nContent-Type: image/jpeg\r\n\r\n'))
      ..add(foto)
      ..add(utf8.encode('\r\n--$corte--'));
    final r = await _ler(_http.post(Uri.parse('$_envio?uploadType=multipart&fields=id'), headers: {'Authorization': 'Bearer $chave', 'Content-Type': 'multipart/related; boundary=$corte'}, body: corpo.takeBytes()));
    if (r['id'] == null) throw const ErroDrive('O Google Drive não confirmou a foto. Tento de novo depois.');
    return '${r['id']}';
  }
}
