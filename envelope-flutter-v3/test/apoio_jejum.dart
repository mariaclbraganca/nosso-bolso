import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/core/cuidar/horarios.dart';
import 'package:nosso_bolso_v3/core/providers/jejum_provider.dart';
import 'package:nosso_bolso_v3/core/providers/saude_provider.dart';
import 'package:nosso_bolso_v3/core/providers/usuarios_provider.dart';
import 'package:nosso_bolso_v3/core/services/app_navigator.dart';
import 'package:nosso_bolso_v3/core/services/cuidar_api_service.dart';
import 'package:nosso_bolso_v3/screens/cuidar/jejum/jejum_screen.dart';
import 'package:nosso_bolso_v3/ui/theme/nb_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'api_falsa.dart';

export 'api_falsa.dart';

class _Perfil extends PerfilUsuarioNotifier {
  @override
  Future<Map<String, dynamic>?> build() async => {'id': 'u1', 'familia_id': 'f1', 'nome': 'Teste'};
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
