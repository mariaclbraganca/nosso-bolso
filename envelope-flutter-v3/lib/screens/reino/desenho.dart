import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/painting.dart';
import '../../ui/theme/nb_theme.dart';
import '../../ui/unicorn/caminho_svg.dart';

part 'desenho_tintas.dart';

/// Um traço da Vila, pronto para pintar: o caminho já está no lugar e as tintas, feitas.
/// [tipo] diz se ele se mexe: c cintila, f flutua, p pulsa, pe e pd são as folhas da porta.
class Traco {
  Traco._(this.caminho, this.cheio, this.linha, this.recorte, this.tipo, this.atraso, this.perna, this.texto, this.textoEm, this.tijolo);
  final ui.Path? caminho, recorte, tijolo;
  final ui.Paint? cheio, linha;
  final String? tipo;
  final double atraso;
  final int? perna;
  final TextPainter? texto;
  final ui.Offset textoEm;
  late final double _aCheio = cheio?.color.a ?? 1, _aLinha = linha?.color.a ?? 1;

  /// Pinta o traço; [alfa] serve para o brilho que acende e apaga.
  void pintar(ui.Canvas c, [double alfa = 1]) {
    if (texto != null) return texto!.paint(c, textoEm);
    if (recorte != null) {
      c.save();
      c.clipPath(recorte!);
    }
    if (cheio != null) c.drawPath(caminho!, cheio!..color = cheio!.color.withValues(alpha: _aCheio * alfa));
    if (tijolo != null) {
      c.save();
      c.clipPath(caminho!);
      c.drawPath(tijolo!, _tintaTijolo);
      c.restore();
    }
    if (linha != null) c.drawPath(caminho!, linha!..color = linha!.color.withValues(alpha: _aLinha * alfa));
    if (recorte != null) c.restore();
  }
}

/// Um desenho inteiro (o fundo, um castelo, um salão): a parte parada vira uma
/// figura guardada, pintada de uma vez; só o que se mexe é pintado a cada quadro.
class Desenho {
  Desenho(Map<String, dynamic> j, Map<String, dynamic> padroes) {
    final clips = [for (final c in j['clips'] as List) caminhoSvg(c['d'] as String).transform(_m4(c['m'] as List?))];
    for (final o in j['ops'] as List) {
      final t = _traco(o as Map<String, dynamic>, clips, padroes);
      (t.tipo == null && t.perna == null ? fixos : vivos).add(t);
      todos.add(t);
    }
  }
  final fixos = <Traco>[], vivos = <Traco>[], todos = <Traco>[];
  ui.Picture? _parado;

  void pintarParado(ui.Canvas c) => c.drawPicture(_parado ??= gravar((k) {
        for (final t in fixos) {
          t.pintar(k);
        }
      }));
}

ui.Picture gravar(void Function(ui.Canvas) f) {
  final g = ui.PictureRecorder();
  f(ui.Canvas(g));
  return g.endRecording();
}

/// Um guardião desenhado: pedaços do corpo intercalados com as quatro pernas,
/// que giram no quadril. A ordem dos pedaços é a do desenho aprovado.
class Figura {
  Figura(Map<String, dynamic> j) : caixa = [for (final v in j['vb'] as List) (v as num).toDouble()] {
    final d = Desenho(j, const {});
    pivos = [for (final p in j['pivos'] as List) ui.Offset((p[0] as num).toDouble(), (p[1] as num).toDouble())];
    var i = 0;
    while (i < d.todos.length) {
      final perna = d.todos[i].perna, ini = i;
      while (i < d.todos.length && d.todos[i].perna == perna) {
        i++;
      }
      final parte = d.todos.sublist(ini, i);
      _trechos.add((perna, gravar((k) {
        for (final t in parte) {
          t.pintar(k);
        }
      })));
    }
  }
  final List<double> caixa; // x, y, largura e altura do desenho original
  late final List<ui.Offset> pivos;
  final _trechos = <(int?, ui.Picture)>[];

  /// Pinta dentro do quadro de 78 por 78, com os pés em (0, 0). [pernas] em graus.
  void pintar(ui.Canvas c, List<double> pernas) {
    final e = math.min(78 / caixa[2], 78 / caixa[3]);
    c.save();
    c.translate(-39 + (78 - caixa[2] * e) / 2 - caixa[0] * e, -74 + (78 - caixa[3] * e) / 2 - caixa[1] * e);
    c.scale(e);
    for (final (perna, figura) in _trechos) {
      if (perna == null) {
        c.drawPicture(figura);
        continue;
      }
      final p = pivos[perna];
      c.save();
      c.translate(p.dx, p.dy);
      c.rotate(pernas[perna] * math.pi / 180);
      c.translate(-p.dx, -p.dy);
      c.drawPicture(figura);
      c.restore();
    }
    c.restore();
  }
}
