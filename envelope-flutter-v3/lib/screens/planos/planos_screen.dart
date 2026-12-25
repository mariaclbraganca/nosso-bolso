import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/mes_provider.dart';
import '../../ui/components/nb_components.dart';
import '../../ui/theme/nb_theme.dart';
import 'futuro_screen.dart';
import '../planejar/planejar_tab.dart';

/// Planejar: Orçamento do mês e Futuro (próximos meses, parcelas, simulações).
enum AbaPlanos { orcamento, futuro }

class PlanosScreen extends ConsumerStatefulWidget {
  const PlanosScreen({super.key});

  @override
  ConsumerState<PlanosScreen> createState() => _PlanosScreenState();
}

class _PlanosScreenState extends ConsumerState<PlanosScreen> {
  AbaPlanos _aba = AbaPlanos.orcamento;

  @override
  Widget build(BuildContext context) {
    final abasMap = <AbaPlanos, String>{
      AbaPlanos.orcamento: 'Orçamento',
      AbaPlanos.futuro: 'Futuro',
    };

    return Scaffold(
      appBar: AppBar(
        // O Orçamento tem os próprios meses; o mês do app vale só no Futuro.
        title: _aba == AbaPlanos.orcamento ? const Text('Planejar') : const TituloMes(),
      ),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: NBSpacing.margemTela, vertical: 8),
              child: Segmentado<AbaPlanos>(
                opcoes: abasMap,
                valor: _aba,
                onChanged: (a) => setState(() => _aba = a),
              ),
            ),
            Expanded(
              child: switch (_aba) {
                AbaPlanos.orcamento => const PlanejarTab(),
                AbaPlanos.futuro => const FuturoScreen(embutido: true),
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Título "Outubro 2026 ▾" que troca o mês de referência do app.
class TituloMes extends ConsumerWidget {
  const TituloMes({super.key});

  Future<void> _escolher(BuildContext context, WidgetRef ref, String mesAtual) async {
    final escolhido = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.all(16),
          children: [
            const TopoSheet(titulo: 'Escolha o mês'),
            const SizedBox(height: 12),
            for (final m in gerarMesesDisponiveis())
              ListTile(
                title: Text(mesLabelLongo(m), style: NBText.corpo),
                selected: m == mesAtual,
                selectedColor: NBColors.verde,
                onTap: () => Navigator.pop(ctx, m),
              ),
          ],
        ),
      ),
    );
    if (escolhido != null) ref.read(mesAtualProvider.notifier).state = escolhido;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mes = ref.watch(mesAtualProvider);
    return GestureDetector(
      onTap: () => _escolher(context, ref, mes),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(child: FittedBox(fit: BoxFit.scaleDown, child: Text(mesLabelLongo(mes), style: NBText.secao))),
          const SizedBox(width: 4),
          const Icon(Icons.keyboard_arrow_down_rounded, size: 20),
        ],
      ),
    );
  }
}
