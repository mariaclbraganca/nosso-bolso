import 'dart:ui' show Path;
import 'package:path_parsing/path_parsing.dart';

/// Transforma um desenho em texto (SVG) em caminho pronto para pintar.
final _prontos = <String, Path>{};
Path caminhoSvg(String d) => _prontos.putIfAbsent(d, () {
      final p = _ParaPath();
      writeSvgPathDataToPath(d, p);
      return p.path;
    });

class _ParaPath extends PathProxy {
  final path = Path();
  @override
  void close() => path.close();
  @override
  void cubicTo(double x1, double y1, double x2, double y2, double x3, double y3) => path.cubicTo(x1, y1, x2, y2, x3, y3);
  @override
  void lineTo(double x, double y) => path.lineTo(x, y);
  @override
  void moveTo(double x, double y) => path.moveTo(x, y);
}
