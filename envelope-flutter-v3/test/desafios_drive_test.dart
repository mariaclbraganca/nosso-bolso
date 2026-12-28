import 'dart:typed_data';
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nosso_bolso_v3/core/cuidar/exercicio/desafios.dart';
import 'package:nosso_bolso_v3/core/cuidar/exercicio/semana_treino.dart';
import 'package:nosso_bolso_v3/core/services/drive_fotos.dart';

/// Só o que o envio usa do login do Google.
class _Google extends Fake implements GoogleSignIn {
  @override
  GoogleSignInAccount? get currentUser => null;
}


final _jpg = Uint8List.fromList([1, 2, 3, 4]);

void main() {
  test('desafios: quem tem cuidado de saúde só recebe respiração, e o mural não conta', () {
    expect(desafiosPara(alerta: true).keys, ['tres']);
    expect(nomeNoMural('tres'), isNot(contains('espir')));
    final h = DateTime(2026, 5, 10);
    final l = [for (final (d, p, m) in [(9, 'forca', 9), (10, 'yoga', 5), (10, 'forca', 9), (11, 'respirar', 3), (12, 'caminhada', 4), (13, 'bicicleta', 20)]) TreinoFeito(DateTime(2026, 5, d), {'p': p, 'min': m})];
    expect(diasDoDesafio(l, h, alerta: false), 2);
    expect(diasDoDesafio(l, h, alerta: true), 4);
    expect(diasDoDesafio(l, null, alerta: true), 0);
    expect([quandoFoi(DateTime(2026, 5, 10, 7, 5), DateTime(2026, 5, 10, 20)), quandoFoi(DateTime(2026, 5, 9, 23), DateTime(2026, 5, 10, 1)), quandoFoi(DateTime(2026, 5, 5), h)], ['Hoje, 7h05', 'Ontem', 'Há 5 dias']);
  });

  test('Drive: acha a pasta, manda a foto inteira e explica cada recusa', () async {
    final pedidos = <http.Request>[];
    final d = DriveFotos(conta: _Google(), cliente: MockClient((r) async {
      pedidos.add(r);
      if (r.method == 'GET') return http.Response('{"files":[]}', 200);
      return http.Response('{"id":"x${pedidos.length}"}', 200);
    }));
    expect(await d.acharPasta('k'), 'x2');
    expect(await d.mandar('k', 'x2', 'a.jpg', _jpg), 'x3');
    expect(pedidos.every((r) => r.headers['Authorization'] == 'Bearer k' && r.url.host == 'www.googleapis.com'), true);
    expect(latin1.decode(pedidos.last.bodyBytes), contains(latin1.decode(_jpg)));
    await d.acharPasta('k', nome: 'Bicicleta', dentro: 'x2');
    expect(pedidos[pedidos.length - 2].url.queryParameters['q'], contains("'x2' in parents"));
    expect(jsonDecode(pedidos.last.body), {'name': 'Bicicleta', 'mimeType': 'application/vnd.google-apps.folder', 'parents': ['x2']});
    await d.mudarDePasta('k', 'foto', de: 'x2', para: 'x9');
    expect((pedidos.last.method, pedidos.last.url.path, pedidos.last.url.queryParameters['addParents'], pedidos.last.url.queryParameters['removeParents']), ('PATCH', '/drive/v3/files/foto', 'x9', 'x2'));
    Future<String> erro(int s, String corpo) async {
      try {
        await DriveFotos(conta: _Google(), cliente: MockClient((_) async => http.Response(corpo, s))).mandar('k', 'p', 'a', _jpg);
        return '';
      } on ErroDrive catch (e) {
        return e.texto;
      }
    }

    expect(await erro(403, 'accessNotConfigured'), contains('não está liberado'));
    expect(await erro(403, 'storageQuotaExceeded'), contains('cheio'));
    expect(await erro(401, ''), contains('entrar de novo'));
    expect(await erro(500, ''), contains('depois'));
    expect(await erro(200, '{}'), contains('não confirmou'));
  });

}
