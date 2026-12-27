part of 'extrato_transacao_card.dart';

extension _Excluir on ExtratoTransacaoCard {
  Future<void> _excluir(BuildContext context, WidgetRef ref) async {
    final id = transacao['id']?.toString();
    if (id == null) return;

    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: NBColors.cartao,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(NBRadius.cartao),
          side: const BorderSide(color: NBColors.linha),
        ),
        title: Text('Mover para lixeira?', style: NBText.secao),
        content: Text(
          'A transação pode ser restaurada depois na Lixeira.',
          style: NBText.corpo.copyWith(color: NBColors.tintaSuave),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancelar', style: NBText.rotulo.copyWith(color: NBColors.tintaSuave)),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: NBColors.estouro,
              minimumSize: const Size(90, 42),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );

    if (confirmar != true) return;

    try {
      await supabase.from('transacoes').update({
        'deleted_at': DateTime.now().toIso8601String(),
      }).eq('id', id);

      HapticFeedback.lightImpact();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Transação movida para a lixeira'),
            behavior: SnackBarBehavior.floating,
            // Com botão, o aviso ficava na tela para sempre; some sozinho em 5 s.
            duration: const Duration(seconds: 5),
            persist: false,
            action: SnackBarAction(
              label: 'Desfazer',
              textColor: NBColors.ambar,
              onPressed: () async {
                await supabase.from('transacoes').update({'deleted_at': null}).eq('id', id);
              },
            ),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao excluir: $e'), backgroundColor: NBColors.estouro),
        );
      }
    }
  }
}
