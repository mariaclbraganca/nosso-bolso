import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/reino/cena.dart';
import '../../core/reino/ficha.dart';
import '../../core/reino/mapa.dart';
import 'desenho.dart';
import 'guardiao_pintor.dart';
import 'vila_arte.dart';

double _onda(double s, double periodo) => (1 - math.cos(2 * math.pi * s / periodo)) / 2;

/// Pinta o que se mexe num desenho: estrelas que cintilam, o que flutua e as folhas da porta.
/// [porta] vai de 0 (fechada) a 1 (aberta); [p] é o lugar do castelo, para achar a dobradiça.
void pintarVivos(Canvas c, Desenho d, double s, {Lugar? p, double porta = 0}) {
  for (final t in d.vivos) {
    switch (t.tipo) {
      case 'c':
        t.pintar(c, 1 - .65 * _onda(s - t.atraso, 2.4));
      case 'p':
        t.pintar(c, 1 - .22 * _onda(s, 1.4));
      case 'f':
        c.save();
        c.translate(0, -5 * _onda(s - t.atraso, 5));
        t.pintar(c);
        c.restore();
      case 'pe' || 'pd' when p != null && porta > 0:
        final dobra = p.x + (t.tipo == 'pe' ? -15 : 15) * p.tam;
        c.save();
        c
          ..translate(dobra, 0)
          ..scale(1 - .88 * porta, 1)
          ..translate(-dobra, 0);
        t.pintar(c);
        c.restore();
      default:
        t.pintar(c);
    }
  }
}

/// O chão da Vila: céu, estrada e castelos. As portas abrem conforme [abriuEm].
class VilaPintor extends CustomPainter {
  VilaPintor(this.arte, this.cena, this.abriuEm, Listenable relogio, {required this.dePerto}) : super(repaint: relogio);

  /// A tela está chegando perto de uma porta: pinta pelo desenho, que não borra.
  final bool Function() dePerto;
  final ArteDoPeriodo arte;
  final VilaCena cena;

  /// Instante (ms da cena) em que a porta de cada castelo começou a abrir.
  final Map<String, double> abriuEm;

  @override
  void paint(Canvas c, Size size) {
    final s = cena.agora / 1000;
    c.scale(size.width / larguraDoMapa);
    final chapa = dePerto() ? null : arte.chapa;
    if (chapa != null) {
      c.drawImageRect(chapa, Rect.fromLTWH(0, 0, chapa.width.toDouble(), chapa.height.toDouble()), Rect.fromLTWH(0, 0, larguraDoMapa, alturaDoMapa(fichasDoReino.length)), Paint()..filterQuality = FilterQuality.medium);
    } else {
      arte.fundo.pintarParado(c);
    }
    pintarVivos(c, arte.fundo, s);
    for (var i = 0; i < fichasDoReino.length; i++) {
      final id = fichasDoReino[i].id, d = arte.castelos[id];
      if (d == null) continue;
      final desde = abriuEm[id];
      if (chapa == null) d.pintarParado(c);
      pintarVivos(c, d, s, p: lugar(i), porta: desde == null ? 0 : ((cena.agora - desde) / 300).clamp(0, 1));
    }
  }

  @override
  bool shouldRepaint(VilaPintor antigo) => antigo.arte != arte;
}

/// Os guardiões, por cima das placas. Quem está mais abaixo no mapa fica na frente.
class GuardioesPintor extends CustomPainter {
  GuardioesPintor(this.arte, this.cena, Listenable relogio) : super(repaint: relogio);
  final VilaArte arte;
  final VilaCena cena;

  @override
  void paint(Canvas c, Size size) {
    c.scale(size.width / larguraDoMapa);
    final fila = cena.andantes.values.toList()..sort((a, b) => ((a.ay ?? a.y)).compareTo(b.ay ?? b.y));
    for (final e in fila) {
      final o = cena.poses[e.g];
      if (o != null) pintarGuardiao(c, arte, e, o, cena.pernasDe[e.g] ?? const [0, 0, 0, 0], cena.agora / 1000);
    }
  }

  @override
  bool shouldRepaint(GuardioesPintor antigo) => false;
}

/// O salão de dentro, com o guardião correndo pelo tapete até o portal. [anda] vai de 0 a 1.
class InteriorPintor extends CustomPainter {
  InteriorPintor(this.arte, this.ficha, this.anda, {this.bonecos = true}) : super(repaint: anda);
  final bool bonecos;
  final VilaArte arte;
  final Ficha ficha;
  final Animation<double> anda;

  static double _trecho(double t, double a, double meio, double b) => t < .55 ? a + (meio - a) * t / .55 : meio + (b - meio) * (t - .55) / .45;

  @override
  void paint(Canvas c, Size size) {
    final d = arte.interior(ficha.id), k = math.max(size.width / 390, size.height / 720), bruto = anda.value, s = bruto * 1.75;
    c.save();
    c
      ..translate((size.width - 390 * k) / 2, (size.height - 720 * k) / 2)
      ..scale(k);
    d.pintarParado(c);
    pintarVivos(c, d, s);
    c.restore();
    if (!bonecos) return;
    final t = const Cubic(.35, .1, .6, 1).transform((bruto / .914).clamp(0, 1));
    final larg = _trecho(t, .44, .40, .18) * size.width, x = _trecho(t, -.24, .24, .41) * size.width + larg / 2;
    final y = _trecho(t, .64, .56, .50) * size.height + larg * 74 / 78, alfa = t < .88 ? 1.0 : 1 - .85 * (t - .88) / .12;
    final dados = guardioes[ficha.guardiao]!, e = larg / 78, passo = s * 18;
    c.save();
    c.translate(x, y - (ficha.show ? 0 : (math.sin(s * 15).abs()) * larg * .09));
    c.scale(e * (dados.olha == -1 ? -1 : 1), e);
    if (ficha.show) {
      c
        ..translate(0, -36)
        ..rotate(s * 15)
        ..translate(0, 36);
    }
    c.saveLayer(const Rect.fromLTWH(-70, -120, 140, 150), Paint()..color = Color.fromRGBO(0, 0, 0, alfa.clamp(0, 1)));
    pintarCorpo(c, arte, ficha.guardiao, [for (final f in const [0.0, math.pi, .9, math.pi + .9]) 30 * math.sin(passo + f)], s);
    c.restore();
    c.restore();
  }

  @override
  bool shouldRepaint(InteriorPintor antigo) => antigo.ficha != ficha;
}
