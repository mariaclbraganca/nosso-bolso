import 'package:flutter/material.dart';
import 'theme/nb_theme.dart';

/// O Android 15 em diante desenha o app por baixo dos botões do celular. Aqui
/// o app inteiro (telas, folhas e avisos) termina acima deles. Com o teclado
/// aberto a faixa some, e quem já se protegia não ganha espaço em dobro.
class AcimaDosBotoes extends StatelessWidget {
  const AcimaDosBotoes({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => ColoredBox(
        color: NBColors.cartao,
        child: SafeArea(top: false, left: false, right: false, child: child),
      );
}
