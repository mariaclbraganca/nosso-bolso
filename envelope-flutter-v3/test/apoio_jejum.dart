import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/core/cuidar/horarios.dart';
import 'package:nosso_bolso_v3/core/providers/jejum_provider.dart';
import 'package:nosso_bolso_v3/core/providers/saude_provider.dart';
import 'package:nosso_bolso_v3/core/providers/usuarios_provider.dart';
import 'package:nosso_bolso_v3/core/services/api_service.dart' show ApiException;
import 'package:nosso_bolso_v3/core/services/app_navigator.dart';
import 'package:nosso_bolso_v3/core/services/cuidar_api_service.dart';
import 'package:nosso_bolso_v3/screens/cuidar/jejum/jejum_screen.dart';
import 'package:nosso_bolso_v3/ui/theme/nb_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Perfil extends PerfilUsuarioNotifier {
  @override
  Future<Map<String, dynamic>?> build() async => {'id': 'u1', 'familia_id': 'f1', 'nome': 'Teste'};
}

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

  Map<String, dynamic> familia = {'somados': 0, 'meta': 0, 'hoje': [], 'participo': false, 'encontro': null};
  List<Map<String, dynamic>> antigos = [];
  @override
  Future<Map<String, dynamic>> familiaCuidando() async => {...familia};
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

Map<String, dynamic> linha(String id, DateTime i, DateTime? f, {num meta = 14}) => {
      'id': id,
      'iniciado_em': i.toUtc().toIso8601String(),
      'finalizado_em': f?.toUtc().toIso8601String(),
      'meta_horas': meta,
      'status': f == null ? 'em_andamento' : 'completo',
    };

/// Uma semana inventada: jejuns, um descanso e água.
List<Map<String, dynamic>> semanaInventada() {
  final h = soDia(DateTime.now());
  return [
    for (final (atras, horas) in const [(6, 13), (5, 14), (3, 12), (2, 14), (1, 14)])
      linha('r$atras', somaDias(h, -atras - 1).add(const Duration(hours: 20)), somaDias(h, -atras - 1).add(Duration(hours: 20 + horas))),
  ];
}

const semCasos = {
  'entrevista': {'saude': ['nenhum']},
  'jejum': {'plano': 14},
};

Future<ProviderContainer> abrirJejum(WidgetTester t, ApiFalsa api,
    {List<Map<String, dynamic>> linhas = const [], double largura = 390, double texto = 1, bool familia = true, List<Override> mais = const [], Widget tela = const JejumScreen()}) async {
  SharedPreferences.setMockInitialValues({});
  t.view.physicalSize = Size(largura, 844);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(ProviderScope(
    overrides: [
      perfilUsuarioLogadoProvider.overrideWith(_Perfil.new),
      jejumLinhasProvider.overrideWith((ref) => Stream.value(linhas)),
      familiaEmJejumProvider.overrideWith((ref) async => familia),
      cuidarApiProvider.overrideWithValue(api),
      historicoPesoProvider.overrideWith((ref, id) async => {
            'registros': [for (final p in [70.5, 71.0, 70.8]) {'peso_kg': p}],
          }),
      ...mais,
    ],
    child: MaterialApp(
      theme: nossoBolsoTheme(),
      navigatorKey: navigatorKey,
      scaffoldMessengerKey: scaffoldMessengerKey,
      builder: (c, w) =>
          MediaQuery(data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(texto), disableAnimations: true), child: w!),
      home: tela,
    ),
  ));
  await assentar(t);
  return ProviderScope.containerOf(t.element(find.byType(MaterialApp)));
}

Future<void> assentar(WidgetTester t) async {
  for (var i = 0; i < 6; i++) {
    await t.pump(const Duration(milliseconds: 120));
  }
}

Future<void> tocar(WidgetTester t, Finder f) async {
  await t.ensureVisible(f.first);
  await t.pump();
  await t.tap(f.first);
  await assentar(t);
}
