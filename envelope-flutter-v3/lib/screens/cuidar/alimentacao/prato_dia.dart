import 'dart:math';
import 'package:flutter/material.dart';
import '../../../core/cuidar/alimentos.dart';
import '../../../core/providers/comida_provider.dart';
import '../../../ui/theme/nb_theme.dart';
import '../pecas/folha.dart';
import '../pecas/icone.dart';
import '../pecas/linhas.dart';
import '../pecas/pecas.dart';

/// O prato do dia: cada grupo que aparece acende um pedaço da borda.
class PratoDoDia extends StatefulWidget {
  const PratoDoDia(this.m, {super.key});
  final MinhaComida m;

  @override
  State<PratoDoDia> createState() => _PratoDoDiaState();
}

class _PratoDoDiaState extends State<PratoDoDia> {
  var _energia = false;

  void _grupos() => abrirFolha(context, 'Os cinco grupos', (c, _) => [
        for (final (i, g) in Grupo.values.indexed)
          Linha(g.nome, texto: widget.m.gruposHoje.contains(g) ? 'Já apareceu hoje' : 'Ainda não apareceu', inicio: Quadro(g.icone), traco: i > 0),
        const SizedBox(height: 8),
        Text('Não é prova. Nem todo dia tem tudo, e o que vale é a semana.', style: apoio),
        BotaoLargo('Entendi', tipo: TipoBotao.principal, onTap: () => Navigator.pop(c)),
      ]);

  @override
  Widget build(BuildContext context) {
    final m = widget.m, g = m.gruposHoje, kcal = m.calorias;
    final (a, b) = faixa(m.somaHoje);
    return Column(children: [
      Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 280),
          child: AspectRatio(
            aspectRatio: 1,
            child: Semantics(
              button: true,
              label: '${g.length} de 5 grupos hoje. ${kcal ? 'Trocar entre grupos e calorias' : 'O que são os grupos'}',
              excludeSemantics: true,
              child: Material(
                color: Colors.transparent,
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => kcal ? setState(() => _energia = !_energia) : _grupos(),
                  child: CustomPaint(
                    painter: _PintaPrato(g),
                    child: Padding(
                      padding: const EdgeInsets.all(66),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Column(mainAxisSize: MainAxisSize.min, children: [
                          if (kcal && _energia) ...[
                            Text('Hoje, por volta de', style: apoio),
                            Text('$a a $b', style: NBText.valorCartao.copyWith(fontSize: 24)),
                            Text('calorias', style: apoio),
                          ] else ...[
                            Text('${g.length} de 5', style: NBText.valorCartao.copyWith(fontSize: 32)),
                            Text('grupos hoje', style: apoio),
                          ],
                          if (kcal) const Icone('troca', tamanho: 18, cor: NBColors.tintaSuave),
                        ]),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      const SizedBox(height: 4),
      ExcludeSemantics(
        child: Wrap(alignment: WrapAlignment.center, spacing: 12, runSpacing: 4, children: [
          for (final x in Grupo.values)
            Row(mainAxisSize: MainAxisSize.min, children: [
              Icone(g.contains(x) ? 'ok' : x.icone, tamanho: 16, cor: g.contains(x) ? NBColors.verdeProfundo : NBColors.tintaSuave),
              const SizedBox(width: 4),
              Flexible(
                child: Text(x.nome, style: apoio.copyWith(color: g.contains(x) ? NBColors.verdeProfundo : null, fontWeight: g.contains(x) ? FontWeight.w700 : null)),
              ),
            ]),
        ]),
      ),
      if (m.hoje.isEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text('O prato vai se enchendo com o que você comer.', textAlign: TextAlign.center, style: apoio),
        ),
      const SizedBox(height: 6),
    ]);
  }
}

class _PintaPrato extends CustomPainter {
  _PintaPrato(this.tem);
  final Set<Grupo> tem;

  @override
  void paint(Canvas c, Size s) {
    final centro = s.center(Offset.zero), e = s.width / 240, r = 98 * e;
    c.drawCircle(centro, 76 * e, Paint()..color = Colors.white);
    const parte = 2 * pi / 5;
    for (final (n, g) in Grupo.values.indexed) {
      final on = tem.contains(g), ini = -pi / 2 - parte / 2 + n * parte + .1;
      c.drawArc(
          Rect.fromCircle(center: centro, radius: r), ini, parte - .2, false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 14 * e
            ..strokeCap = StrokeCap.round
            ..color = on ? NBColors.verde : const Color(0xFFC3D3CB));
      final p = centro + Offset.fromDirection(ini + (parte - .2) / 2, r);
      c.drawCircle(p, 19 * e, Paint()..color = on ? NBColors.verde : Colors.white);
      pintarIcone(c, g.icone, p, 24 * e, on ? Colors.white : NBColors.tintaSuave);
    }
  }

  @override
  bool shouldRepaint(_PintaPrato o) => o.tem.length != tem.length || !o.tem.containsAll(tem);
}
