import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:nosso_bolso_v3/core/plano/plano_mes.dart';
import 'package:nosso_bolso_v3/core/providers/compras_provider.dart';
import 'package:nosso_bolso_v3/core/providers/fixos_provider.dart';
import 'package:nosso_bolso_v3/core/providers/plano_provider.dart';
import 'package:nosso_bolso_v3/core/providers/jejum_provider.dart';
import 'package:nosso_bolso_v3/core/services/cuidar_api_service.dart';
import 'package:nosso_bolso_v3/core/providers/seu_dia_provider.dart' show contasDoMesTodasProvider;
import 'package:nosso_bolso_v3/core/providers/usuarios_provider.dart';
import 'package:nosso_bolso_v3/screens/shell/barra_modulo.dart';
import 'package:nosso_bolso_v3/screens/shell/shell_screen.dart';
import 'package:nosso_bolso_v3/ui/theme/nb_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'apoio_comida.dart' show ApiFalsa, diaTexto, refeicao, respondido;

class _Perfil extends PerfilUsuarioNotifier {
  @override
  Future<Map<String, dynamic>?> build() async => {'id': 'u', 'familia_id': 'f', 'nome': 'Ana Souza'};
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  setUpAll(() => initializeDateFormatting('pt_BR'));

  testWidgets('Escolha do módulo mostra os três módulos com o resumo de cada', (t) async {
    final l = LimiteMes(
      mes: '2026-10',
      receitas: const [],
      contasDoMes: const [],
      compromissos: const [],
      envelopes: const [{'id': 'm', 'valor_planejado': 2722}],
      compras: const [(valor: 56, envelopeId: 'm', forma: 'credito')],
    );
    t.view.physicalSize = const Size(800, 3000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    Modulo? escolhido;
    await t.pumpWidget(ProviderScope(
      overrides: [
        perfilUsuarioLogadoProvider.overrideWith(_Perfil.new),
        limiteMesProvider.overrideWith((ref) => AsyncValue.data(l)),
        fixosStreamProvider.overrideWith((ref) => Stream.value(const [])),
        comprasPendentesProvider.overrideWith((ref) async => [{'id': 'c1'}, {'id': 'c2'}]),
        cuidarApiProvider.overrideWithValue(ApiFalsa(p: respondido(), d: [
          {'data': diaTexto(), 'refeicoes': [refeicao('Almoço', 'Arroz e feijão', {'arroz': 4, 'feijao': 1})]},
        ])),
        jejumLinhasProvider.overrideWith((ref) => Stream.value(const [])),
        contasDoMesTodasProvider.overrideWithValue(const []),
      ],
      child: MaterialApp(theme: nossoBolsoTheme(), home: EscolhaModuloScreen(onEscolher: (m) => escolhido = m)),
    ));
    for (var i = 0; i < 4; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(t.takeException(), isNull);
    expect(find.text('Olá, Ana'), findsOneWidget);
    expect(find.text('Como está o seu dia?'), findsOneWidget);
    expect(find.text('Jardim da Calma'), findsOneWidget);
    expect(find.text('Torre dos Sonhos'), findsOneWidget);
    expect(find.text(brl(2666)), findsOneWidget);
    expect(find.text('Compras a confirmar'), findsOneWidget);
    expect(find.text('2 de 5 grupos'), findsOneWidget);
    expect(find.text('hora de comer'), findsOneWidget);
    expect(find.text('vamos nos conhecer?'), findsOneWidget);
    await t.tap(find.text('Cozinha da Raposinha'));
    expect(escolhido, Modulo.alimentacao);
  });

  testWidgets('Barra com 3 itens deixa o + no meio', (t) async {
    var lancou = false;
    await t.pumpWidget(MaterialApp(
      theme: nossoBolsoTheme(),
      home: Scaffold(
        bottomNavigationBar: BarraModulo(
          itens: [itemBarra('Hoje', Icons.today), itemBarra('Semana', Icons.bar_chart), itemBarra('Histórico', Icons.history)],
          ativo: 0,
          onItem: (_) {},
          onLancar: () => lancou = true,
        ),
      ),
    ));
    final xMais = t.getCenter(find.text('Lançar')).dx;
    expect(t.getCenter(find.text('Semana')).dx, lessThan(xMais));
    expect(t.getCenter(find.text('Histórico')).dx, greaterThan(xMais));
    await t.tap(find.text('Lançar'));
    expect(lancou, isTrue);
  });

}
