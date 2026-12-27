import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/guia/trabalho.dart';
import '../../../ui/theme/nb_theme.dart';
import '../../../ui/unicorn/unicorn.dart';
import '../../cuidar/pecas/tela_simples.dart';
import '../../sheets/comum.dart' show avisar;

/// Mensagens prontas: a pessoa copia, muda o que quiser e manda.
class ClienteTela extends StatelessWidget {
  const ClienteTela({super.key});

  @override
  Widget build(BuildContext context) => TelaSimples('Falar com cliente', filhos: [
        const GuiaFala(UnicornType.happy, 'O que está acontecendo? Eu já deixo a mensagem pronta.', mais: 'Você copia, muda o que quiser e manda. O aplicativo não manda nada sozinho para ninguém.'),
        for (final (t, m) in mensagensDeCliente)
          CartaoCuidar(titulo: t, filhos: [
            SelectableText(m, style: NBText.corpo),
            BotaoLargo('Copiar a mensagem', onTap: () async {
              await Clipboard.setData(ClipboardData(text: m));
              avisar('Copiada. É só colar na conversa.');
            }),
          ]),
      ]);
}
