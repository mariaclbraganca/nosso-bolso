import 'package:flutter/material.dart';
import '../../../ui/unicorn/caminho_svg.dart';
import '../../../core/cuidar/exercicio/movimentos.dart';
import '../../../ui/theme/nb_theme.dart';
import '../pecas/linhas.dart' show apoio;
import '../pecas/pecas.dart';

const _silhueta = 'M46 56h58q12 0 14 14l10 78q0 8-7 8t-8-7L103 88v62q2 40-3 116H81L76 172h-2l-5 94H50Q45 190 47 150V88L37 149q-1 7-8 7t-7-8L32 70q2-14 14-14z';

void _corpo(Canvas c, Color cor) {
  final p = Paint()..color = cor;
  c
    ..drawCircle(const Offset(75, 24), 18, p)
    ..drawRect(const Rect.fromLTWH(67, 38, 16, 18), p)
    ..drawPath(caminhoSvg(_silhueta), p);
}

/// Onde dói: toque no desenho ou nos nomes.
class CorpoDores extends StatelessWidget {
  const CorpoDores({super.key, required this.dores, required this.onTap});
  final List<String> dores;
  final ValueChanged<String> onTap;

  /// Os pontos de cada parte; as do lado aparecem dos dois lados.
  static List<Offset> _pontos(String k) {
    final (_, x, y) = regioes[k]!;
    return [Offset(x, y), if (x != 75) Offset(150 - x, y)];
  }

  @override
  Widget build(BuildContext context) {
    final desenho = AspectRatio(
      aspectRatio: 150 / 285,
      child: LayoutBuilder(
        builder: (_, m) {
          final e = m.maxWidth / 150;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: (d) {
              final p = d.localPosition / e;
              final perto = regioes.keys.map((k) => (k, _pontos(k).map((o) => (o - p).distance).reduce((a, b) => a < b ? a : b))).reduce((a, b) => a.$2 <= b.$2 ? a : b);
              if (perto.$2 < 24) onTap(perto.$1);
            },
            child: CustomPaint(size: Size.infinite, painter: _Dores(dores)),
          );
        },
      ),
    );
    final nomes = Column(children: [
      for (final e in regioes.entries)
        Padding(padding: const EdgeInsets.only(bottom: 6), child: SizedBox(width: double.infinity, child: Opcao(e.value.$1, marcada: dores.contains(e.key), onTap: () => onTap(e.key)))),
    ]);
    return Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
      Expanded(child: ExcludeSemantics(child: desenho)),
      const SizedBox(width: 12),
      Expanded(child: nomes),
    ]);
  }
}

class _Dores extends CustomPainter {
  _Dores(this.dores);
  final List<String> dores;

  @override
  void paint(Canvas c, Size s) {
    c.scale(s.width / 150);
    _corpo(c, const Color(0xFFBBD7EA));
    for (final k in regioes.keys) {
      final on = dores.contains(k);
      for (final o in CorpoDores._pontos(k)) {
        c
          ..drawCircle(o, on ? 12 : 9, Paint()..color = on ? NBColors.estouro : Colors.white.withValues(alpha: .75))
          ..drawCircle(o, on ? 12 : 9, Paint()..color = on ? NBColors.estouro : NBColors.reserva..style = PaintingStyle.stroke..strokeWidth = 1.6);
      }
    }
  }

  @override
  bool shouldRepaint(_Dores o) => o.dores.join() != dores.join();
}

/// Frente e costas: quanto mais escuro, mais vezes o músculo treinou.
class MapaMusculos extends StatelessWidget {
  const MapaMusculos(this.vezes, {super.key});
  final Map<String, int> vezes;

  @override
  Widget build(BuildContext context) {
    final maior = vezes.values.fold(1, (a, b) => a > b ? a : b);
    Widget lado(String nome, bool frente) => Expanded(
          child: Column(children: [
            SizedBox(height: 210, child: AspectRatio(aspectRatio: 120 / 270, child: CustomPaint(painter: _Musculos(vezes, maior, frente)))),
            const SizedBox(height: 4),
            Text(nome, style: apoio),
          ]),
        );
    return Column(children: [
      ExcludeSemantics(child: Row(children: [lado('Frente', true), lado('Costas', false)])),
      const SizedBox(height: 6),
      Text('Mais escuro: treinou mais vezes', textAlign: TextAlign.center, style: apoio),
    ]);
  }
}

class _Musculos extends CustomPainter {
  _Musculos(this.vezes, this.maior, this.frente);
  final Map<String, int> vezes;
  final int maior;
  final bool frente;

  @override
  void paint(Canvas c, Size s) {
    c
      ..scale(s.width / 120)
      ..translate(-15, 0);
    _corpo(c, NBColors.linha);
    void area(String g, double x, double y, double w, double h, double r) {
      final n = vezes[g] ?? 0;
      if (n == 0) return;
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(r)), Paint()..color = NBColors.verde.withValues(alpha: .2 + .8 * n / maior));
    }

    if (frente) {
      area('empurrar', 50, 62, 50, 28, 12);
      area('empurrar', 33, 72, 11, 42, 5);
      area('empurrar', 106, 72, 11, 42, 5);
      area('abdomen', 55, 96, 40, 42, 10);
    } else {
      area('costas', 50, 62, 50, 58, 14);
      area('quadril', 50, 130, 50, 28, 12);
    }
    area('pernas', 50, 162, 21, 54, 10);
    area('pernas', 79, 162, 21, 54, 10);
  }

  @override
  bool shouldRepaint(_Musculos o) => o.vezes.toString() != vezes.toString();
}

/// Folha de "onde dói": uma escolha por toque.
class ListaRegioes extends StatelessWidget {
  const ListaRegioes({super.key, this.marcadas = const [], required this.onTap});
  final List<String> marcadas;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (_, m) => Wrap(spacing: 8, runSpacing: 8, children: [
          for (final e in regioes.entries)
            SizedBox(
              width: MediaQuery.textScalerOf(context).scale(1) > 1.25 ? m.maxWidth : (m.maxWidth - 8) / 2,
              child: Opcao(e.value.$1, marcada: marcadas.contains(e.key), onTap: () => onTap(e.key)),
            ),
        ]),
      );
}
