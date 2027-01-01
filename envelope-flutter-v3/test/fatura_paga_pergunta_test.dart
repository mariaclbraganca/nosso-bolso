import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/core/providers/contas_provider.dart';
import 'package:nosso_bolso_v3/core/providers/fixos_provider.dart';
import 'package:nosso_bolso_v3/core/services/boleto_nubank.dart';
import 'package:nosso_bolso_v3/screens/planejar/sheets/sheet_boleto.dart';
import 'package:nosso_bolso_v3/ui/theme/nb_theme.dart';

Map<String, dynamic> _conta(String id, String nome) => {'id': id, 'nome': nome, 'valor': 100.0, 'pago': false, 'dia_vencimento': 7, 'mes': '2027-03'};

Future<void> _abrir(WidgetTester t, String emissor) async {
  t.view.physicalSize = const Size(780, 1688);
  t.view.devicePixelRatio = 2;
  addTearDown(t.view.reset);
  await t.pumpWidget(ProviderScope(
    overrides: [
      fixosStreamProvider.overrideWith((ref) => Stream.value([_conta('1', 'Energia'), _conta('2', 'Fatura Azul'), _conta('3', 'Cartão Bia')])),
      contasMesProvider.overrideWith((ref, mes) async => <Map<String, dynamic>>[]),
    ],
    child: MaterialApp(
      theme: nossoBolsoTheme(),
      home: Scaffold(body: SheetBoleto(mes: '2027-03', aviso: {'id': 'a', 'tipo': 'pago', 'emissor': emissor, 'valor': 50.0, 'dia': '2027-03-01', 'quem': 'Ana'})),
    ),
  ));
  await t.pump(const Duration(milliseconds: 300));
  await t.tap(find.text('Conta nova').first);
  await t.pump(const Duration(milliseconds: 600));
}

void main() {
  testWidgets('Pagamento de fatura: só oferece as faturas e não pergunta se lembra', (t) async {
    await _abrir(t, emissorFatura);
    expect(find.textContaining('Fatura Azul'), findsWidgets);
    expect(find.textContaining('Cartão Bia'), findsWidgets);
    expect(find.textContaining('Energia'), findsNothing);
    expect(find.text('Na próxima, reconhecer sozinho'), findsNothing);
  });

  testWidgets('Pagamento de boleto: continua sem as faturas', (t) async {
    await _abrir(t, 'EXEMPLO S/A');
    expect(find.textContaining('Energia'), findsWidgets);
    expect(find.textContaining('Fatura Azul'), findsNothing);
    expect(find.text('Na próxima, reconhecer sozinho'), findsOneWidget);
  });
}
