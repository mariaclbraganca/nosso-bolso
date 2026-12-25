import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/screens/planos/widgets/fixos_card.dart';
import 'package:nosso_bolso_v3/ui/theme/nb_theme.dart';

void main() {
  testWidgets('Conta com pagamento parcial mostra o pago e o que falta', (t) async {
    var parte = 0;
    await t.pumpWidget(MaterialApp(
      theme: nossoBolsoTheme(),
      home: Scaffold(
        body: FixosCard(
          fixo: const {'nome': 'Fatura Azul', 'valor': 6000.50, 'valor_pago': 4500.25, 'pago': false, 'dia_vencimento': 7},
          selecionado: false,
          modoSelecao: false,
          onTogglePago: (_) {},
          onTap: () {},
          onLongPress: () {},
          onEditar: () {},
          onExcluir: () {},
          onPagarParte: () => parte++,
        ),
      ),
    ));
    expect(find.text(brl(1500.25)), findsOneWidget); // o número grande é o que falta
    expect(find.text('de ${brl(6000.50)} · já pago ${brl(4500.25)}'), findsOneWidget);
    await t.tap(find.byIcon(Icons.more_vert_rounded));
    await t.pumpAndSettle();
    await t.tap(find.text('Pagar parte'));
    await t.pumpAndSettle();
    expect(parte, 1);
  });
}
