import 'package:flutter/material.dart';
import '../../../core/cuidar/exercicio/evolucao.dart';
import '../../../ui/theme/nb_theme.dart';

/// A linha de uma medida. A escala nunca fica apertada a ponto de fazer uma
/// diferença pequena parecer grande.
class LinhaDaMedida extends StatelessWidget {
  const LinhaDaMedida(this.k, this.serie, {super.key});
  final String k;
  final List<({int semana, double valor})> serie;

  @override
  Widget build(BuildContext context) {
    final u = medidas[k]!.$2;
    if (serie.length < 2) return Text('${numero(serie.first.valor)} $u na semana ${serie.first.semana}', style: NBText.corpo);
    return Semantics(
      image: true,
      label: '${medidas[k]!.$1}: ${[for (final p in serie) 'semana ${p.semana}, ${numero(p.valor)} $u'].join('; ')}',
      child: AspectRatio(aspectRatio: 3, child: CustomPaint(painter: _Linha(serie))),
    );
  }
}

class _Linha extends CustomPainter {
  _Linha(this.s);
  final List<({int semana, double valor})> s;

  @override
  void paint(Canvas c, Size t) {
    c.scale(t.width / 300);
    final vs = [for (final p in s) p.valor], maior = vs.reduce((a, b) => a > b ? a : b), menor = vs.reduce((a, b) => a < b ? a : b);
    final meio = (maior + menor) / 2, faixa = (maior - menor) * 1.4 < 6 ? 6.0 : (maior - menor) * 1.4;
    Offset ponto(int i) => Offset(34 + i * 232 / (s.length - 1), 50 - (vs[i] - meio) / faixa * 56);
    final tinta = Paint()
      ..color = NBColors.linha
      ..strokeWidth = 1;
    c.drawLine(const Offset(14, 82), const Offset(286, 82), tinta);
    c.drawPath(
        Path()..addPolygon([for (var i = 0; i < s.length; i++) ponto(i)], false),
        Paint()
          ..color = NBColors.verde
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2);
    void texto(String x, Offset o, {bool forte = false}) {
      final p = TextPainter(
        text: TextSpan(text: x, style: NBText.legenda.copyWith(fontSize: 13 * 300 / t.width, color: forte ? NBColors.tinta : NBColors.tintaSuave, fontWeight: forte ? FontWeight.w700 : null)),
        textDirection: TextDirection.ltr,
      )..layout();
      p.paint(c, o - Offset(p.width / 2, 0));
    }

    for (var i = 0; i < s.length; i++) {
      final o = ponto(i), ponta = i == 0 || i == s.length - 1;
      c
        ..drawCircle(o, 6, Paint()..color = NBColors.cartao)
        ..drawCircle(o, 4.5, Paint()..color = NBColors.verde);
      if (ponta) texto(numero(vs[i]), o - Offset(0, 11 + 13 * 390 / t.width), forte: true);
      if (ponta || s.length <= 6) texto('sem ${s[i].semana}', Offset(o.dx, 84));
    }
  }

  @override
  bool shouldRepaint(_Linha o) => o.s != s;
}
