import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/envelopes_provider.dart';
import '../../core/services/api_service.dart';
import 'comum.dart';

/// Categoria temporária: botão para mantê-la nos próximos meses.
class BotaoTornarFixa extends ConsumerWidget {
  const BotaoTornarFixa({super.key, required this.envelope});
  final Map<String, dynamic> envelope;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (envelope['temporaria_mes'] == null) return const SizedBox.shrink();
    return TextButton.icon(
      icon: const Icon(Icons.push_pin_outlined),
      label: const Text('Tornar fixa (aparece nos próximos meses)'),
      onPressed: () async {
        try {
          final p = perfilOuErro(ref);
          await ApiService.put('/envelopes/${envelope['id']}?familia_id=${p['familia_id']}', {'tornar_fixa': true});
          ref.invalidate(envelopesProvider);
          avisar('"${envelope['nome_envelope']}" agora é uma categoria fixa.');
          if (context.mounted) Navigator.of(context).pop(true);
        } catch (e) {
          avisar(mensagemErro(e), erro: true);
        }
      },
    );
  }
}
