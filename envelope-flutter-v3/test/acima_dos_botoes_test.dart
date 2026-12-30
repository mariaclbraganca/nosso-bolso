import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/core/cuidar/alimentos.dart';
import 'package:nosso_bolso_v3/core/providers/auth_provider.dart';
import 'package:nosso_bolso_v3/core/providers/comida_provider.dart';
import 'package:nosso_bolso_v3/main.dart';
import 'package:nosso_bolso_v3/screens/cuidar/alimentacao/alimentacao_screen.dart';
import 'package:nosso_bolso_v3/core/services/aparelho_cuidar.dart';
import 'package:nosso_bolso_v3/screens/cuidar/alimentacao/navegacao.dart';
import 'package:nosso_bolso_v3/ui/acima_dos_botoes.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthState;
import 'apoio_comida.dart';

const _altura = 844.0, _botoes = 48.0;

void _comBotoes(WidgetTester t) {
  t.view.physicalSize = const Size(390, _altura);
  t.view.devicePixelRatio = 1;
  t.view.padding = t.view.viewPadding = const FakeViewPadding(top: 30, bottom: _botoes);
  addTearDown(t.view.reset);
}

void main() {
  testWidgets('o app de verdade termina acima dos botões do Android', (t) async {
    _comBotoes(t);
    await t.pumpWidget(ProviderScope(
        overrides: [authStateProvider.overrideWith((ref) => const Stream<AuthState>.empty())], child: const NossoBolsoApp()));
    await t.pump();
    expect(t.getRect(find.byType(Scaffold)).bottom, _altura - _botoes);
    expect(MediaQuery.paddingOf(t.element(find.byType(Scaffold))).bottom, 0); // sem espaço em dobro
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });

  testWidgets('no fim da tela do prato, Guardar aparece inteiro', (t) async {
    final api = ApiFalsa(p: respondido(), d: [{'data': diaTexto(), 'refeicoes': const []}])..casaTem = casaCheia();
    final c = await abrirJejum(t, api, tela: const AcimaDosBotoes(child: AlimentacaoScreen()), mais: [
      aparelhoProvider.overrideWithValue(AparelhoFalso()),
      contasDaSemanaProvider.overrideWithValue(0),
    ]);
    _comBotoes(t);
    c.read(pratoProvider.notifier).state = Prato(qual: refeicoes.first, itens: const {'arroz': 4});
    c.read(telaComidaProvider.notifier).state = TelaComida.prato;
    await assentar(t);
    await t.drag(find.byType(SingleChildScrollView).first, const Offset(0, -5000));
    await assentar(t);
    expect(t.getRect(find.text('Guardar')).bottom, lessThan(_altura - _botoes));
  });

  testWidgets('com o teclado aberto não sobra faixa', (t) async {
    _comBotoes(t);
    t.view.padding = const FakeViewPadding(top: 30);
    t.view.viewInsets = const FakeViewPadding(bottom: 336);
    await t.pumpWidget(MaterialApp(
        builder: (_, w) => AcimaDosBotoes(child: w!), home: const Scaffold(body: SizedBox.expand(key: Key('corpo')))));
    expect(t.getRect(find.byKey(const Key('corpo'))).bottom, _altura - 336);
  });
}
