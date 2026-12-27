import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:nosso_bolso_v3/core/services/comprovante_service.dart';
import 'package:nosso_bolso_v3/screens/planos/espera_comprovante.dart';

void main() {
  final foto = Uint8List.fromList([1]);
  http.Response certo() => http.Response(jsonEncode({'candidates': [{'content': {'parts': [{'text': '{"valor": 10.5, "data": "2026-01-02", "favorecido": "Loja"}'}]}}]}), 200);
  Future<(DadosComprovante?, List<Map>)> com(List<Object> respostas) async {
    final pedidos = <Map>[];
    final r = await ComprovanteService.ler(foto, 'image/png', pausa: Duration.zero, enviar: (c) async {
      pedidos.add(c);
      final x = respostas[pedidos.length - 1];
      return x is http.Response ? x : throw x;
    });
    return (r, pedidos);
  }

  test('serviço ocupado: insiste e lê', () async {
    final (r, p) = await com([http.Response('', 503), http.Response('', 503), certo()]);
    expect(r?.valor, 10.5);
    expect(p.length, 3);
  });
  test('opção não aceita: pede do jeito antigo', () async {
    final (r, p) = await com([http.Response('', 400), certo()]);
    expect(r?.favorecido, 'Loja');
    expect((p.last['generationConfig'] as Map).containsKey('thinkingConfig'), isFalse);
  });
  test('desiste sem travar', () async {
    expect((await com([TimeoutException(''), TimeoutException('')])).$1, isNull);
    expect((await com([Exception('sem chave')])).$2.length, 1);
    expect((await com([http.Response('', 403)])).$1, isNull);
  });

  testWidgets('a espera fica na tela até terminar, e dá para parar', (t) async {
    late BuildContext ctx;
    await t.pumpWidget(MaterialApp(home: Builder(builder: (c) {
      ctx = c;
      return const Text('contas');
    })));
    var fim = Completer<int?>();
    int? veio;
    esperarLeitura(ctx, fim.future).then((v) => veio = v);
    await t.pump(const Duration(seconds: 30));
    expect(find.text('Lendo o comprovante'), findsOneWidget);
    fim.complete(7);
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(find.text('Lendo o comprovante'), findsNothing);
    expect(veio, 7);

    fim = Completer<int?>();
    veio = 1;
    esperarLeitura(ctx, fim.future).then((v) => veio = v);
    await t.pump(const Duration(seconds: 1));
    await t.tap(find.text('Parar e informar à mão'));
    await t.pump(const Duration(seconds: 1));
    expect(veio, isNull);
    fim.complete(7);
    await t.pump(const Duration(seconds: 1));
    expect(find.text('contas'), findsOneWidget, reason: 'terminar depois não fecha a tela de trás');
  });
}
