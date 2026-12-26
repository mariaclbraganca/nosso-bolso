import 'dart:math';
import 'package:flutter/material.dart';
import '../../../core/cuidar/horarios.dart';
import '../../../core/cuidar/jejum_regras.dart';
import '../../../ui/theme/nb_theme.dart';
import '../pecas/icone.dart';
import '../pecas/pecas.dart';

/// O arco aberto embaixo, com as etapas no caminho e o tempo no meio.
class ArcoJejum extends StatelessWidget {
  const ArcoJejum({super.key, required this.momento, required this.plano, required this.mostrarFalta, required this.onTrocar});
  final MomentoJejum momento;
  final int plano;
  final bool mostrarFalta;
  final VoidCallback onTrocar;

  @override
  Widget build(BuildContext context) {
    final m = momento, rotulo = rotuloDoTempo(m, plano, mostrarFalta), valor = valorDoTempo(m, plano, mostrarFalta);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 370),
        child: AspectRatio(
          aspectRatio: 300 / 262,
          child: CustomPaint(
            painter: _ArcoPainter(m),
            child: Semantics(
              button: true,
              label: '$rotulo: $valor. ${m.etapa.nome}. Trocar entre o que passou e o que falta',
              excludeSemantics: true,
              onTap: onTrocar,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onTrocar,
                child: FractionallySizedBox(
                  widthFactor: .58,
                  heightFactor: .62,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Text(rotulo, style: NBText.corpo.copyWith(fontSize: 16, color: NBColors.tintaSuave)),
                      const SizedBox(height: 4),
                      Text(valor, style: NBText.saldo.copyWith(height: 1.1)),
                      const SizedBox(height: 8),
                      const CircleAvatar(radius: 22, backgroundColor: CorCuidar.trilho, child: Icone('troca', cor: NBColors.tintaSuave)),
                    ]),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

String rotuloDoTempo(MomentoJejum m, int plano, bool falta) => m.parado
    ? 'Seu plano'
    : m.parte >= 1
        ? (m.emJejum ? 'Tempo total' : 'Hora do próximo')
        : '${falta ? 'Falta' : 'Passou'} (${((falta ? 1 - m.parte : m.parte) * 100).round()}%)';

String valorDoTempo(MomentoJejum m, int plano, bool falta) =>
    m.parado ? '$plano horas' : relogio(m.parte >= 1 || !falta ? m.passou : m.falta);

class _ArcoPainter extends CustomPainter {
  _ArcoPainter(this.m);
  final MomentoJejum m;

  static const _comeco = 128 * pi / 180, _volta = 284 * pi / 180, _raio = 122.0, _centro = Offset(150, 142);
  static const _jejum = [Color(0xFF0E6B57), Color(0xFF84AA1E), Color(0xFFE28714)];
  static const _comer = [Color(0xFFD98E1C), Color(0xFFE6A532), Color(0xFFF0BE5A)];

  Offset _ponto(double p) => _centro + Offset.fromDirection(_comeco + _volta * p, _raio);
  Color _tom(double q) {
    final c = m.emJejum ? _jejum : _comer;
    return q < .5 ? Color.lerp(c[0], c[1], q * 2)! : Color.lerp(c[1], c[2], q * 2 - 1)!;
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 300);
    final caixa = Rect.fromCircle(center: _centro, radius: _raio);
    Paint traco(Color c, double w) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = w;
    canvas
      ..drawArc(caixa, _comeco, _volta, false, traco(CorCuidar.trilho, 27))
      ..drawArc(caixa, _comeco, _volta, false, traco(const Color(0xFFF8F9FB), 2.5));

    final p = m.parado ? 0.0 : m.parte.clamp(0.0, 1.0);
    if (p > .004) {
      canvas.drawArc(
        caixa, _comeco, _volta * p, false,
        traco(Colors.white, 27)
          ..shader = SweepGradient(
            colors: [_tom(0), _tom(.5), _tom(1), _tom(1), _tom(0), _tom(0)],
            // depois do fim a cor segue um pouco, para a ponta redonda não mudar
            stops: [0, _volta * p / 2 / (2 * pi), _volta * p / (2 * pi), _volta * p / (2 * pi) + .05, .97, 1],
            transform: const GradientRotation(_comeco),
          ).createShader(caixa),
      );
      if (p > .06) pintarIcone(canvas, 'seta', _ponto(p), 20, NBColors.tinta, giro: _comeco + _volta * p + pi / 2);
    }
    // A etapa atual por último, para ficar por cima.
    final ordem = [for (var i = 0; i < m.etapas.length; i++) if (i != m.etapaAtual) i, m.etapaAtual];
    for (final i in ordem) {
      final e = m.etapas[i], atual = i == m.etapaAtual, c = _ponto(e.inicio);
      if (i == 0 && !atual) continue;
      canvas.drawCircle(c, atual ? 25 : 12, Paint()..color = Colors.white);
      if (atual) canvas.drawCircle(c, 25, traco(m.emJejum ? const Color(0xFF5F8C1A) : NBColors.ambarBarra, 3));
      pintarIcone(canvas, e.icone, c, atual ? 30 : 15, atual || e.inicio <= p ? CorCuidar.brasa : const Color(0xFF7A828A));
    }
  }

  @override
  bool shouldRepaint(_ArcoPainter o) => o.m.parte != m.parte || o.m.emJejum != m.emJejum || o.m.etapaAtual != m.etapaAtual || o.m.parado != m.parado;
}
