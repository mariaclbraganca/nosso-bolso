import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../ui/unicorn/caminho_svg.dart';
import '../../../core/cuidar/exercicio/aula.dart';
import '../../../core/cuidar/exercicio/guia_aula.dart';
import '../../../core/services/midia_treino.dart';
import '../../../ui/theme/nb_theme.dart';
import '../pecas/linhas.dart';
import 'midia_tela.dart';

/// O que aparece enquanto o Ultrax fala.
class CenaDaAula extends StatefulWidget {
  const CenaDaAula(this.g, {super.key, this.abertura = false});
  final GuiaAula g;
  final bool abertura;

  @override
  State<CenaDaAula> createState() => _CenaDaAulaState();
}

class _CenaDaAulaState extends State<CenaDaAula> {
  int _ar = 0;
  bool _fez = false;
  Cena? _antes;

  GuiaAula get g => widget.g;

  void _posicao(double p) {
    final c = g.cena;
    if (c.ar.length < 2) return;
    final de = c.de ?? 0, meio = de + ((c.ate ?? 1) - de) / 2, k = p < meio ? 0 : 1;
    if (k != _ar && mounted) setState(() => _ar = k);
  }

  /// O movimento passou inteiro: a próxima frase pode vir.
  void _passou() {
    if (g.umaVez && mounted && !_fez) setState(() => _fez = true);
    g.passou();
  }

  Widget _video(String v, {Cena? c, VoidCallback? aoPassar}) => VideoTreino(
        v,
        de: c?.de ?? 0, ate: c?.ate ?? 1, ritmo: g.cena.ritmo, pausado: g.pausado || (c != null && _fez),
        aoPassar: aoPassar, aoMudar: c == null ? null : _posicao,
        reserva: movNaReserva(v) == null ? null : FigurasMovimento(movNaReserva(v)!),
      );

  @override
  Widget build(BuildContext context) {
    final c = widget.abertura ? Cena(video: g.aula.partes.first.falas.map((f) => f.cena.video).whereType<String>().firstOrNull ?? g.aula.video, de: 0, ate: 0) : g.cena;
    if (!identical(_antes, c) && !widget.abertura) {
      _antes = c;
      _ar = 0;
      _fez = false;
    }
    if (c.parVideo case (final e, final s)) return _Par(_video(e), _video(s, aoPassar: _passou));
    if (c.parClose case (final e, final s)) return _Par(_Foto(e), _Foto(s));
    final z = c.zoom, dica = c.ar.isEmpty ? '' : c.ar[c.ar.length > 1 ? _ar : 0];
    return Moldura(
      filho: Stack(fit: StackFit.expand, children: [
        if (c.close != null)
          _Foto(c.close!)
        else if (c.video != null)
          Transform.scale(
            scale: z?.escala ?? 1,
            alignment: z == null ? Alignment.center : Alignment(z.x * 2 - 1, z.y * 2 - 1),
            child: Stack(fit: StackFit.expand, children: [
              _video(c.video!, c: c, aoPassar: _passou),
              if (c.seta != null) CustomPaint(painter: _PintaSeta(c.seta!)),
            ]),
          ),
        if (dica.isNotEmpty)
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              margin: const EdgeInsets.all(10),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(color: NBColors.verdeProfundo, borderRadius: BorderRadius.circular(20)),
              child: Text(dica, style: forte.copyWith(color: Colors.white)),
            ),
          ),
      ]),
    );
  }
}

String? movNaReserva(String video) => videoDoMovimento.entries.where((e) => video.startsWith(e.key) || e.value == video).map((e) => e.key).firstOrNull;

class _Foto extends StatelessWidget {
  const _Foto(this.nome);
  final String nome;

  @override
  Widget build(BuildContext context) => Image.asset(closeDoMovimento(nome), fit: BoxFit.cover, errorBuilder: (_, __, ___) => const SizedBox.expand());
}

/// "Assim não" e "Assim sim", lado a lado.
class _Par extends StatelessWidget {
  const _Par(this.erro, this.certo);
  final Widget erro, certo;

  @override
  Widget build(BuildContext context) {
    Widget lado(Widget w, String t, Color cor) => Expanded(
          child: Column(children: [Moldura(filho: w), const SizedBox(height: 4), Text(t, textAlign: TextAlign.center, style: forte.copyWith(color: cor))]),
        );
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      lado(erro, '✕ Assim não', NBColors.estouro),
      const SizedBox(width: 8),
      lado(certo, '✓ Assim sim', NBColors.verde),
    ]);
  }
}

/// A seta do movimento, desenhada sobre um quadro de 640 por 360.
class _PintaSeta extends CustomPainter {
  _PintaSeta(this.s);
  final Seta s;

  @override
  void paint(Canvas c, Size t) {
    c.scale(t.width / 640, t.height / 360);
    final p = caminhoSvg(s.caminho), linha = Paint()
      ..color = NBColors.verde
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round;
    c.drawPath(p, linha);
    for (final m in p.computeMetrics()) {
      _ponta(c, m.getTangentForOffset(m.length)!.position, m.getTangentForOffset(m.length)!.vector);
      if (s.duplo) _ponta(c, m.getTangentForOffset(0)!.position, -m.getTangentForOffset(0)!.vector);
    }
  }

  void _ponta(Canvas c, Offset o, Offset v) {
    c
      ..save()
      ..translate(o.dx, o.dy)
      ..rotate(math.atan2(v.dy, v.dx))
      ..drawPath(Path()..moveTo(14, 0)..lineTo(-12, -14)..lineTo(-12, 14)..close(), Paint()..color = NBColors.verde)
      ..restore();
  }

  @override
  bool shouldRepaint(_PintaSeta o) => o.s != s;
}
