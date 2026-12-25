import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/envelopes_provider.dart';
import '../../core/services/api_service.dart';
import '../../ui/components/nb_components.dart';
import '../../ui/theme/nb_theme.dart';
import 'comum.dart';
import 'sheet_remanejar.dart';

/// Confirma e arquiva a categoria; com saldo, oferece transferir antes.
Future<void> excluirCategoria(BuildContext context, WidgetRef ref, Map<String, dynamic> env) async {
  final estado = EstadoEnvelope(env);
  final resposta = await showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: NBColors.cartao,
      title: Text('Excluir ${estado.nome}?', style: NBText.secao),
      content: Text(
        estado.saldo != 0
            ? 'Ela ainda tem ${brl(estado.saldo)}. Esse valor fica preso na categoria arquivada. '
                'Remaneje para outra categoria antes de excluir.'
            : 'Ele sai da lista. Os lançamentos antigos continuam no extrato.',
        style: NBText.corpo,
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
        if (estado.saldo > 0)
          TextButton(onPressed: () => Navigator.pop(ctx, 'remanejar'), child: const Text('Transferir orçamento')),
        TextButton(
          onPressed: () => Navigator.pop(ctx, 'excluir'),
          child: const Text('Excluir', style: TextStyle(color: NBColors.estouro)),
        ),
      ],
    ),
  );
  if (!context.mounted || resposta == null) return;
  final nav = Navigator.of(context);
  if (resposta == 'remanejar') {
    nav.pop();
    abrirSheet(nav.context, SheetRemanejar(origemId: env['id'] as String));
    return;
  }
  try {
    final p = perfilOuErro(ref);
    await ApiService.delete('/envelopes/${env['id']}', familiaId: p['familia_id'] as String);
    ref.invalidate(envelopesProvider);
    avisar('${estado.nome} arquivado.');
    nav.pop(true);
  } catch (e) {
    avisar(mensagemErro(e), erro: true);
  }
}
