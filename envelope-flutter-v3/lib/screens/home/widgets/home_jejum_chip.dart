import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/cuidar/jejum_regras.dart';
import '../../../core/providers/jejum_provider.dart';
import '../../../core/services/app_navigator.dart';
import '../../cuidar/jejum/avisos_jejum.dart' show avisosJejumProvider;
import '../../../ui/theme/nb_theme.dart';

/// Chip discreto com o jejum em andamento; toque abre Minha Vida › Jejum.
/// Só mostra tempo e fase — nada de finanças cruza para o jejum.
class HomeJejumChip extends ConsumerWidget {
  const HomeJejumChip({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(avisosJejumProvider); // mantém os avisos do celular em dia
    final ativo = ref.watch(jejumAtivoProvider);
    if (ativo == null) return const SizedBox.shrink();
    // Atualiza o tempo a cada minuto.
    return StreamBuilder<void>(
      stream: Stream.periodic(const Duration(minutes: 1)),
      builder: (context, _) => JejumChip(
        decorrido: DateTime.now().difference(ativo.inicio),
        metaHoras: ativo.meta ?? planoInicial.toDouble(),
        onTap: () => abrirDestino(Destino.jejum),
      ),
    );
  }
}

class JejumChip extends StatelessWidget {
  const JejumChip({super.key, required this.decorrido, required this.metaHoras, required this.onTap});
  final Duration decorrido;
  final double metaHoras;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final etapa = etapasCorpo.lastWhere((e) => decorrido.inMinutes >= e.inicio * 60, orElse: () => etapasCorpo.first);
    final tempo = '${decorrido.inHours}h${(decorrido.inMinutes % 60).toString().padLeft(2, '0')}';
    final pronto = decorrido.inMinutes >= metaHoras * 60;
    return Padding(
      padding: const EdgeInsets.only(bottom: NBSpacing.s),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Material(
          color: NBColors.lavandaClara,
          borderRadius: BorderRadius.circular(999),
          child: InkWell(
            borderRadius: BorderRadius.circular(999),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Text(
                pronto ? 'Jejum de $tempo · você chegou onde queria!' : 'Jejum há $tempo · ${etapa.nome}',
                style: NBText.rotulo.copyWith(fontSize: 13, color: NBColors.lavanda),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
