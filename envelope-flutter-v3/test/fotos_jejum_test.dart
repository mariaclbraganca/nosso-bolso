import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/screens/cuidar/jejum/navegacao.dart';
import 'apoio_fotos.dart';
import 'apoio_jejum.dart';

void main() {
  testWidgets('fotos do jejum', (t) async {
    await t.runAsync(carregarLetras);
    final agora = DateTime.now();
    for (final ativo in [true, false]) {
      final api = ApiFalsa(p: {...semCasos, 'jejum': {'plano': 14, 'peso': true}});
      final c = await abrirJejum(t, api, linhas: [
        ...semanaInventada().take(ativo ? 5 : 4),
        if (ativo) linha('a', agora.subtract(const Duration(hours: 9, minutes: 25)), null, meta: 16),
        if (!ativo) linha('z', agora.subtract(const Duration(hours: 17)), agora.subtract(const Duration(hours: 3))),
      ]);
      t.view.physicalSize = const Size(390, 1500);
      for (final tela in TelaJejum.values) {
        if (tela == TelaJejum.resumo) {
          if (!ativo) continue;
          c.read(encerramentoProvider.notifier).state = (inicio: agora.subtract(const Duration(hours: 9, minutes: 25)), fim: agora, como: 'ok');
        }
        c.read(telaJejumProvider.notifier).state = tela;
        await assentar(t);
        await foto(t, 'j_${ativo ? 'on' : 'off'}_${tela.name}');
      }
      await t.pumpWidget(const SizedBox());
    }
  }, skip: pastaFotos.isEmpty);
}
