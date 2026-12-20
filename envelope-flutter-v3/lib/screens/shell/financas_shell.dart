import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../extrato/extrato_screen.dart';
import '../home/home_screen.dart';
import '../lancar/lancar.dart';
import '../planos/contas_tab.dart';
import '../planos/planos_screen.dart';
import 'barra_modulo.dart';
import 'shell_screen.dart' show abaFinancasProvider;

/// Finanças: Início · Extrato · [+ Lançar] · Contas · Planejar.
/// Cartões abre pela fatura no Início; Patrimônio e Configurações, pelo topo do Início.
class FinancasShell extends ConsumerWidget {
  const FinancasShell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final aba = ref.watch(abaFinancasProvider);
    return Scaffold(
      body: IndexedStack(
        index: aba,
        children: const [HomeScreen(), ExtratoScreen(naBarra: true), ContasScreen(), PlanosScreen()],
      ),
      bottomNavigationBar: BarraModulo(
        itens: [
          itemBarra('Início', Icons.home_outlined, Icons.home_rounded),
          itemBarra('Extrato', Icons.format_list_bulleted_rounded),
          itemBarra('Contas', Icons.receipt_outlined, Icons.receipt_rounded),
          itemBarra('Planejar', Icons.insights_outlined, Icons.insights_rounded),
        ],
        ativo: aba,
        onItem: (i) => ref.read(abaFinancasProvider.notifier).state = i,
        onLancar: () => abrirNovoLancamento(context),
      ),
    );
  }
}
