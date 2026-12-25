import 'dart:async';
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/core/services/envio_captura.dart';
import 'package:nosso_bolso_v3/core/services/notificacao_fila_service.dart';
import 'package:nosso_bolso_v3/core/services/sino_familia.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';

const _rota = '/api/v1/compras/notificacao-nubank';
const _chave = 'fila_notificacoes_pendentes';
String _item(double v) => jsonEncode({'endpoint': _rota, 'body': {'estabelecimento': 'Loja Exemplo', 'valor': v}});

Future<List<String>> _noDisco() async {
  final p = await SharedPreferences.getInstance();
  await p.reload();
  return p.getStringList(_chave) ?? [];
}

void main() {
  final enviados = <Map<String, dynamic>>[];
  var avisos = 0;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    enviados.clear();
    avisos = 0;
    SinoFamilia.aoCapturar = () => avisos++;
    avisos = 0;
    NotificacaoFilaService.pausa = const Duration(milliseconds: 20);
    NotificacaoFilaService.remetente = () async => (familiaId: 'f', usuarioId: 'u');
    NotificacaoFilaService.enviar = (_, b) async {
      enviados.add(b);
      return 201;
    };
  });
  tearDown(() => SinoFamilia.aoCapturar = null);

  test('o que o ouvinte guardou com o app fechado sobe sem reiniciar o app', () async {
    await SharedPreferences.getInstance(); // o app aberto já tem a cópia dele, vazia
    // o ouvinte em segundo plano grava direto no celular, fora dessa cópia
    await SharedPreferencesStorePlatform.instance.setValue('StringList', 'flutter.$_chave', [_item(10), _item(20)]);
    await NotificacaoFilaService.flush();
    expect(enviados.map((b) => b['valor']), [10, 20]);
    expect(enviados.first['familia_id'], 'f');
    expect(enviados.first['usuario_id'], 'u');
    expect(await _noDisco(), isEmpty);
    expect(avisos, 1); // as telas releem uma vez só
  });

  test('servidor fora do ar: tenta de novo sozinho e envia uma vez só', () async {
    var n = 0;
    NotificacaoFilaService.enviar = (_, b) async {
      if (++n == 1) throw TimeoutException('dormindo');
      enviados.add(b);
      return 201;
    };
    await enviarCaptura(_rota, {'valor': 30.0});
    expect(await _noDisco(), hasLength(1));
    expect(avisos, 0);
    await Future<void>.delayed(const Duration(milliseconds: 120));
    expect(enviados, hasLength(1));
    expect(await _noDisco(), isEmpty);
    expect(avisos, 1);
  });

  test('captura que entra durante um envio não se perde nem vai duas vezes', () async {
    final solta = Completer<void>();
    NotificacaoFilaService.enviar = (_, b) async {
      if (enviados.isEmpty) await solta.future;
      enviados.add(b);
      return 201;
    };
    final a = enviarCaptura(_rota, {'valor': 1.0});
    await Future<void>.delayed(const Duration(milliseconds: 10));
    final b = enviarCaptura(_rota, {'valor': 2.0});
    final c = NotificacaoFilaService.flush(); // volta ao app no meio
    await Future<void>.delayed(const Duration(milliseconds: 10));
    solta.complete();
    await Future.wait([a, b, c]);
    expect(enviados.map((x) => x['valor']), [1, 2]);
    expect(await _noDisco(), isEmpty);
  });

  test('sem login fica guardada; login vencido (401) também; recusa definitiva sai', () async {
    NotificacaoFilaService.remetente = () async => null;
    await enviarCaptura(_rota, {'valor': 5.0});
    expect(await _noDisco(), hasLength(1));
    NotificacaoFilaService.remetente = () async => (familiaId: 'f', usuarioId: 'u');
    NotificacaoFilaService.pausa = const Duration(minutes: 5);
    NotificacaoFilaService.enviar = (_, __) async => 401;
    await NotificacaoFilaService.flush();
    expect(await _noDisco(), hasLength(1));
    NotificacaoFilaService.enviar = (_, __) async => 422;
    await NotificacaoFilaService.flush();
    expect(await _noDisco(), isEmpty);
  });

  test('chegou antes de as telas existirem: avisa quando elas abrem', () {
    SinoFamilia.aoCapturar = null;
    SinoFamilia.capturou();
    var releu = 0;
    SinoFamilia.aoCapturar = () => releu++;
    expect(releu, 1);
  });
}
