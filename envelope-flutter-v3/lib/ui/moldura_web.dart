import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'theme/nb_theme.dart';

/// No computador, o app fica no meio, na largura de um celular grande.
class MolduraWeb extends StatelessWidget {
  const MolduraWeb({super.key, required this.child, this.web = kIsWeb});
  final Widget child;
  final bool web;
  static const largura = 520.0;

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    if (!web || mq.size.width <= largura) return child;
    return ColoredBox(
      color: NBColors.linha,
      child: Center(child: SizedBox(width: largura, child: MediaQuery(data: mq.copyWith(size: Size(largura, mq.size.height)), child: ClipRect(child: child)))),
    );
  }
}
