import 'package:flutter/material.dart';
import 'package:path_parsing/path_parsing.dart';
import 'dart:math';

/// Ícones do módulo Cuidar, desenhados por nós num quadro de 24 x 24.
const _r = 'a'; // círculos e caixas viram caminho com arcos
String _circulo(num x, num y, num r) => 'M${x - r} $y$_r$r $r 0 1 0 ${2 * r} 0$_r$r $r 0 1 0 ${-2 * r} 0z';
String _caixa(num x, num y, num w, num h, num r) => 'M${x + r} ${y}h${w - 2 * r}$_r$r $r 0 0 1 $r ${r}v${h - 2 * r}'
    '$_r$r $r 0 0 1 ${-r} ${r}h${-(w - 2 * r)}$_r$r $r 0 0 1 ${-r} ${-r}v${-(h - 2 * r)}$_r$r $r 0 0 1 $r ${-r}z';

final _tracos = <String, String>{
  'prato': 'M7 3v7a2 2 0 0 0 4 0V3M9 12v9M16 3c-2 2-2.5 5-2 9h2v9',
  'gota': 'M12 4c4 5 5.5 7.5 5.5 10a5.5 5.5 0 0 1-11 0C6.5 11.5 8 9 12 4z',
  'reserva': '${_caixa(5, 8, 13, 9, 2)}M20.5 11v3M8 11v3M11 11v3',
  'chama': 'M12 3c1 4 5 6 5 11a5 5 0 0 1-10 0c0-2 1-3 2-4 0 2 1 2.5 2 2.5C12 9 10.5 6 12 3z',
  'lua': 'M18 14.5A7.5 7.5 0 0 1 9.5 6 7.5 7.5 0 1 0 18 14.5z',
  'tigela': 'M4 11h16a8 8 0 0 1-16 0zM9 20h6M9 4v3M13 3v4',
  'ampulheta': 'M7 3h10M7 21h10M8 3c0 5 8 6 8 9s-8 4-8 9M16 3c0 5-8 6-8 9s8 4 8 9',
  'som': 'M4 10v4h4l5 4V6L8 10zM16.5 9a4 4 0 0 1 0 6M19 6.5a8 8 0 0 1 0 11',
  'relogio': '${_circulo(12, 13, 8)}M12 9v4l3 2M9 2h6',
  'casa': 'M4 11l8-7 8 7M6 9.5V20h12V9.5M10 20v-6h4v6',
  'x': 'M6 6l12 12M18 6L6 18',
  'lapis': 'M5 19l1-4L16 5l3 3L9 18z',
  'ok': 'M6 12.5l4 4 8-9',
  'copo': 'M6 5h12l-1.5 15h-9zM6.7 11h10.6',
  'garrafa': 'M9 3h6v3H9zM9 6c0 2-2 2.5-2 5v8a2 2 0 0 0 2 2h6a2 2 0 0 0 2-2v-8c0-2.5-2-3-2-5M7 13h10',
  'troca': 'M5 9h14l-4-4M19 15H5l4 4',
  'pontos': '${_circulo(5, 12, .8)}${_circulo(12, 12, .8)}${_circulo(19, 12, .8)}',
  'sino': 'M6 17V11a6 6 0 0 1 12 0v6l1 1H5zM10 21h4',
  'lixo': 'M5 7h14M9 7V4h6v3M7 7l1 14h8l1-14',
  'seta': 'M5 12h14M13 6l6 6-6 6',
  'volta': 'M15 5l-7 7 7 7',
  'vai': 'M9 5l7 7-7 7',
  'mais': 'M12 5v14M5 12h14',
  'menos': 'M5 12h14',
  'refaz': 'M5 12a7 7 0 1 0 2-5L5 9M5 4v5h5',
  'dia': '${_caixa(5, 4, 14, 17, 2)}M9 9h6M9 13h6M9 17h3',
  'livro': 'M12 6c-2-2-5-2-8-2v14c3 0 6 0 8 2 2-2 5-2 8-2V4c-3 0-6 0-8 2zM12 6v14',
  'eu': '${_circulo(12, 8, 4)}M4 21c0-5 4-7 8-7s8 2 8 7',
  'camera': 'M4 8h4l1.5-2.5h5L16 8h4v11H4z${_circulo(12, 13, 3.5)}',
  'mic': '${_caixa(9, 3, 6, 11, 3)}M6 11a6 6 0 0 0 12 0M12 17v4',
  'barras': 'M4 6v12M7 6v12M11 6v12M13.5 6v12M17 6v12M20 6v12',
  'marca': 'M7 4h10v16l-5-4-5 4z',
  'feijao': 'M7 5c4-2 9 0 11 5s-1 9-5 9c-3 0-3-3-5-5S3 7 7 5z',
  'graos': 'M12 21V8M12 8c-3-1-3-4 0-6 3 2 3 5 0 6zM12 14c-4 0-5-2-5-5 3 0 5 2 5 5zM12 14c4 0 5-2 5-5-3 0-5 2-5 5z',
  'folha': 'M5 19C4 10 9 4 20 4c0 11-6 16-15 15zM5 19l8-8',
  'fruta': 'M12 8c-3-2-7 0-7 5 0 4 3 8 5 8 1 0 1-.5 2-.5s1 .5 2 .5c2 0 5-4 5-8 0-5-4-7-7-5zM12 8c0-3 1-4 3-5',
  'ovo': 'M12 3c4 0 7 6 7 11a7 7 0 0 1-14 0c0-5 3-11 7-11z',
  'cesta': 'M4 10h16l-2 10H6zM8 10l3-6M16 10l-3-6',
  'gente': '${_circulo(9, 8, 3.5)}M3 20c0-4 2.5-6 6-6s6 2 6 6M15.5 5a3.5 3.5 0 0 1 0 6.5M17.5 14.5c2.5.8 3.5 2.7 3.5 5.5',
  'exame': 'M9 3h6M10 3v11a2 2 0 0 0 4 0V3M10 10h4M5 21h14',
  'escudo': 'M12 3l7 3v6c0 5-3 8-7 9-4-1-7-4-7-9V6z',
  'desce': 'M12 5v14M6 13l6 6 6-6',
  'sobe': 'M12 19V5M6 11l6-6 6 6',
  'nuvem': 'M7 18a4 4 0 0 1 0-8a5 5 0 0 1 10 0a4 4 0 0 1 0 8z',
  'sol': '${_circulo(12, 12, 4)}M12 2v2M12 20v2M2 12h2M20 12h2M5 5l1.5 1.5M17.5 17.5L19 19M5 19l1.5-1.5M17.5 6.5L19 5',
  'estrela': 'M12 4l2.4 5 5.6.7-4.1 3.8 1.1 5.5-5-2.8-5 2.8 1.1-5.5L4 9.700 9.600 9z',
  'coracao': 'M12 20C4 14 3 10 5 7q3.500-4 7 0q3.500-4 7 0c2 3 1 7-7 13z',
  'bike': '${_circulo(6, 16, 4)}${_circulo(18, 16, 4)}M6 16l4-8h5l3 8M10 8l3 8M15 8l-1-3h3M8 6h3',
  'corda': '${_circulo(12, 7, 2.5)}M12 9.5v5M12 14.5l-3 4M12 14.5l3 4M12 11.5l-6 1M12 11.5l6 1M6 12.500C-1 24 25 24 18 12.500',
  'passo': 'M13 4a2 2 0 1 0 0 4a2 2 0 1 0 0-4M12 9l-2 5 4 3v4M10 14l-3 6M12 9l4 3',
  'fone': 'M6 3h4l2 5-3 2q2 4 5 5l2-3 5 2v4q-1 3-4 2C10 18 4 11 4 6q0-2 2-3z',
  'etiqueta': 'M4 4h8l8 8-8 8-8-8zM8 8h.01',
  'cofre': '${_caixa(4, 6, 16, 13, 1)}${_circulo(12, 12.5, 3)}',
  'lista': 'M8 6h12M8 12h12M8 18h12M4 6h.01M4 12h.01M4 18h.01',
  'dias': 'M4 6h16v14H4zM4 10h16M8 3v4M16 3v4',
  'balanca': '${_caixa(4, 4, 16, 16, 3)}M8 10a5 5 0 0 1 8 0zM12 10l1-2',
};

final _prontos = <String, Path>{};

Path caminhoDoIcone(String nome) => _prontos.putIfAbsent(nome, () {
      final p = _ParaPath();
      writeSvgPathDataToPath(_tracos[nome] ?? _tracos['ok'], p);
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

/// Desenha o ícone em volta de [centro]; [giro] em radianos.
void pintarIcone(Canvas c, String nome, Offset centro, double tamanho, Color cor, {double giro = 0}) {
  final k = tamanho / 24;
  c
    ..save()
    ..translate(centro.dx, centro.dy)
    ..rotate(giro)
    ..scale(k)
    ..translate(-12, -12)
    ..drawPath(
        caminhoDoIcone(nome),
        Paint()
          ..color = cor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round)
    ..restore();
}

class Icone extends StatelessWidget {
  const Icone(this.nome, {super.key, this.tamanho = 24, this.cor});
  final String nome;
  final double tamanho;
  final Color? cor;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: CustomPaint(
          size: Size.square(tamanho),
          painter: _IconePainter(nome, cor ?? DefaultTextStyle.of(context).style.color ?? Colors.black),
        ),
      );
}

class _IconePainter extends CustomPainter {
  _IconePainter(this.nome, this.cor);
  final String nome;
  final Color cor;

  @override
  void paint(Canvas canvas, Size size) =>
      pintarIcone(canvas, nome, size.center(Offset.zero), min(size.width, size.height), cor);

  @override
  bool shouldRepaint(_IconePainter o) => o.nome != nome || o.cor != cor;
}
