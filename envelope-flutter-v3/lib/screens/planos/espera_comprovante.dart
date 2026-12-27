import 'package:flutter/material.dart';
import '../../ui/theme/nb_theme.dart';

/// Janela que fica na tela até a leitura terminar. A pessoa pode parar de
/// esperar e informar à mão; nesse caso, ou se a leitura falhar, volta null.
Future<T?> esperarLeitura<T>(BuildContext context, Future<T?> leitura) async {
  var aberta = true;
  final nav = Navigator.of(context, rootNavigator: true);
  leitura.then<T?>((v) => v, onError: (_) => null).then((v) {
    if (aberta && nav.mounted) nav.pop(v);
  });
  final r = await showDialog<T>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => AlertDialog(
      backgroundColor: NBColors.cartao,
      title: Text('Lendo o comprovante', style: NBText.secao),
      content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        const LinearProgressIndicator(minHeight: 8, color: NBColors.verde, semanticsLabel: 'Lendo o comprovante'),
        const SizedBox(height: 14),
        Text('Leva alguns segundos. Depois, você confere antes de registrar o pagamento.', style: NBText.corpo),
      ]),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Parar e informar à mão'))],
    ),
  );
  aberta = false;
  return r;
}
