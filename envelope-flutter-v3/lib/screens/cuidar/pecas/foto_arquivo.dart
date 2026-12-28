import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/widgets.dart';

/// Foto guardada no celular; no navegador, a que a pessoa acabou de escolher.
class FotoArquivo extends StatelessWidget {
  const FotoArquivo(this.caminho, {super.key, this.width, this.height, this.fit, this.cacheWidth, this.semanticLabel, this.seFaltar = const SizedBox.shrink()});
  final String caminho;
  final double? width, height;
  final BoxFit? fit;
  final int? cacheWidth;
  final String? semanticLabel;
  final Widget seFaltar;

  @override
  Widget build(BuildContext context) => !kIsWeb
      ? Image.file(File(caminho), width: width, height: height, fit: fit, cacheWidth: cacheWidth, semanticLabel: semanticLabel, errorBuilder: (_, __, ___) => seFaltar)
      : !caminho.startsWith('blob:')
          ? seFaltar // foto guardada em outro aparelho
          : Image.network(caminho, width: width, height: height, fit: fit, semanticLabel: semanticLabel, errorBuilder: (_, __, ___) => seFaltar);
}
