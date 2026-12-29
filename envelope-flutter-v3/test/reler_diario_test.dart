import 'dart:async';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:nosso_bolso_v3/core/cuidar/horarios.dart';
import 'package:nosso_bolso_v3/core/providers/comida_provider.dart';
import 'package:nosso_bolso_v3/core/providers/cuidar_provider.dart';
import 'package:nosso_bolso_v3/screens/cuidar/alimentacao/navegacao.dart';
import 'package:nosso_bolso_v3/screens/shell/shell_screen.dart';
import 'apoio_comida.dart';

/// Servidor que segura a resposta do diário até o teste liberar.
class ApiLenta extends ApiFalsa {
  ApiLenta({super.p, super.d});
  Completer<void>? espera;
  @override
  Future<List<Map<String, dynamic>>> dias(String de, String ate) async {
    final resposta = [...d];
    await espera?.future;
    return resposta;
  }
}

/// Site e celular abertos ao mesmo tempo, na conta da mesma pessoa.
void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));
  Map<String, dynamic> dia(List<Map<String, dynamic>> r) => {'data': diaTexto(), 'refeicoes': r};
  final cafe = refeicao('Café da manhã', 'Pão', {'pao': 1}), almoco = refeicao('Almoço', 'Arroz', {'arroz': 4});

  void sairEVoltar(WidgetTester t) {
    for (final s in [AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed]) {
      t.binding.handleAppLifecycleStateChanged(s);
    }
  }

  testWidgets('voltar ao app relê o diário mudado no outro aparelho', (t) async {
    final a = ApiFalsa(p: respondido(), d: [dia([cafe])])..casaTem = casaCheia();
    final c = await abrirJejum(t, a, tela: const ShellScreen());
    final sub = c.listen(minhaComidaProvider, (_, __) {});
    await assentar(t);
    expect([for (final r in c.read(minhaComidaProvider)!.hoje) r.qual], ['Café da manhã']);
    a.d = [dia([almoco])];
    sairEVoltar(t);
    await assentar(t);
    expect([for (final r in c.read(minhaComidaProvider)!.hoje) r.qual], ['Almoço']);

    // Corrigindo uma refeição, a lista espera.
    c.read(pratoProvider.notifier).state = const Prato(qual: 'Almoço', itens: {'arroz': 4}, indice: 0);
    a.d = [dia([cafe])];
    sairEVoltar(t);
    await assentar(t);
    expect([for (final r in c.read(minhaComidaProvider)!.hoje) r.qual], ['Almoço']);
    sub.close();
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 4)); // as contas tentam de novo em 3 s
  });

  testWidgets('o que se registra durante a leitura não some da tela', (t) async {
    final a = ApiLenta(p: respondido(), d: [dia([cafe])])..casaTem = casaCheia();
    final c = await abrirComida(t, a), cuidar = c.read(cuidarProvider.notifier);
    final trava = a.espera = Completer<void>();
    final lendo = cuidar.atualizar();
    await assentar(t);
    await cuidar.guardarDia(DateTime.now(), {'refeicoes': [cafe, almoco]});
    a.espera = null;
    trava.complete();
    await assentar(t);
    await lendo;
    expect([for (final r in c.read(cuidarProvider).value!.dia(soDia(DateTime.now()))['refeicoes'] as List) (r as Map)['q']], ['Café da manhã', 'Almoço']);
  });
}
