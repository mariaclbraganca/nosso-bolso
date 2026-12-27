import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/cuidar/alimentos.dart';
import '../../../core/cuidar/exames.dart';
import '../../../core/providers/comida_provider.dart';
import '../../../ui/theme/nb_theme.dart';
import '../pecas/linhas.dart';
import '../pecas/pecas.dart';
import '../pecas/raposa_tela.dart';
import 'exames_comida.dart' show SeloExame;
import 'navegacao.dart';

class DetalheExame extends ConsumerWidget {
  const DetalheExame(this.m, {super.key});
  final MinhaComida m;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final k = ref.watch(marcadorProvider), h = m.exames.historia(k);
    if (h.isEmpty) return const TopoComida('Meus exames', para: TelaComida.exames);
    final x = marcadores[k]!, r = h.last.$2, ajuda = m.exames.alvos.contains(k), c = m.exames.comparar(k);
    final emCasa = [
      for (final a in x.alimentos)
        if (contem({a: 1}, m.eu.evita).isEmpty) for (final k in m.casa.doPrato(a)) m.casa.nome(k),
    ];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TopoComida(x.nome, para: TelaComida.exames),
      raposaNa('resultado', texto: ajuda ? null : 'Veja o que é. Quem explica o resultado é o médico.'),
      CartaoCuidar(meio: true, filhos: [
        Text(numero(r.valor), style: NBText.saldo.copyWith(fontSize: 44, height: 1.15)),
        Text('${x.unidade} · referência: ${r.referencia}', textAlign: TextAlign.center, style: apoio),
        SeloExame(r.estado),
      ]),
      CartaoCuidar(titulo: h.length > 1 ? 'Evolução' : 'Seu primeiro ponto', filhos: [
        Semantics(
          image: true,
          label: '${x.nome}: ${[for (final (d, v) in h) '${numero(v.valor)} em ${mesLongo(d)}'].join(', ')}',
          excludeSemantics: true,
          child: AspectRatio(aspectRatio: 300 / 170, child: CustomPaint(painter: _Grafico(h.length > 6 ? h.sublist(h.length - 6) : h))),
        ),
        const SizedBox(height: 8),
        c == null ? Text('No próximo exame, a linha começa a contar a sua história.', style: apoio) : Text(c, style: NBText.corpo),
      ]),
      CartaoCuidar(titulo: 'O que é', filhos: [
        Text(x.oQueE, style: NBText.corpo),
        if (x.nota.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text(x.nota, style: apoio)),
      ]),
      if (ajuda)
        CartaoCuidar(titulo: 'No prato', filhos: [
          Text(x.comer, style: NBText.corpo),
          const SizedBox(height: 8),
          Text('Na sua despensa agora', style: apoio),
          const SizedBox(height: 6),
          if (emCasa.isEmpty)
            Text('Nada marcado agora.', style: NBText.corpo)
          else
            Wrap(spacing: 8, runSpacing: 8, children: [for (final n in emCasa) Etiqueta(n)]),
          BotaoLargo('Ver a ideia de hoje', tipo: TipoBotao.principal, onTap: () => ref.irComida(TelaComida.hoje)),
        ]),
      if (r.estado != Estado.ok)
        CartaoCuidar(titulo: 'Converse com o médico', filhos: [
          Text(
              '${ajuda ? 'A comida ajuda, mas a causa precisa ser vista.' : 'Este resultado não se corrige só com comida.'} Não comece suplemento por conta própria: '
              '${k == 'ferr' || k == 'vitd' ? 'ferro e vitamina D em excesso fazem mal' : 'a dose errada pode fazer mal'}.',
              style: NBText.corpo),
        ]),
    ]);
  }
}

/// Linha do tempo com a faixa de referência ao fundo; o texto repete os números.
class _Grafico extends CustomPainter {
  _Grafico(this.h);
  final List<(DateTime, Resultado)> h;

  @override
  void paint(Canvas c, Size s) {
    final v = [for (final (_, r) in h) r.valor], a = h.last.$2.de, b = h.last.$2.ate;
    double menor(double x, double y) => x < y ? x : y;
    double maior(double x, double y) => x > y ? x : y;
    final topoV = v.reduce(maior), baixo = menor(v.reduce(menor), a ?? v.first);
    // Uma referência muito alta esmagaria a linha: aí ela só vai até a borda.
    final alto = maior(maior(topoV, a ?? topoV), b != null && b < topoV * 1.6 ? b : topoV);
    final d = alto == baixo ? 1.0 : alto - baixo, lo = baixo - d * .25, hi = alto + d * .3;
    const cima = 8.0, margem = 26.0;
    final base = s.height - margem;
    double y(double n) => (base - (n - lo) / (hi - lo) * (base - cima)).clamp(cima, base);
    double x(int i) => h.length == 1 ? s.width / 2 : 34 + i * (s.width - 68) / (h.length - 1);
    void escrever(String t, Offset meio, TextStyle estilo, {bool esquerda = false}) {
      final p = TextPainter(text: TextSpan(text: t, style: estilo), textDirection: TextDirection.ltr)..layout();
      p.paint(c, esquerda ? meio : Offset((meio.dx - p.width / 2).clamp(0, s.width - p.width), meio.dy - p.height / 2));
    }

    final y1 = b == null ? cima : y(b), y2 = a == null ? base : y(a);
    c.drawRRect(RRect.fromLTRBR(0, y1, s.width, maior(y2, y1 + 2), const Radius.circular(6)), Paint()..color = NBColors.verdeClaro);
    if (y2 - y1 > 20) escrever('referência', Offset(8, y1 + 2), apoio.copyWith(fontSize: 12, color: NBColors.verdeProfundo), esquerda: true);
    final traco = Path();
    for (var i = 0; i < v.length; i++) {
      i == 0 ? traco.moveTo(x(i), y(v[i])) : traco.lineTo(x(i), y(v[i]));
    }
    c.drawPath(
        traco,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..color = NBColors.verdeProfundo);
    for (var i = 0; i < v.length; i++) {
      final p = Offset(x(i), y(v[i]));
      c.drawCircle(p, 8, Paint()..color = NBColors.cartao);
      c.drawCircle(p, 6, Paint()..color = NBColors.verdeProfundo);
      escrever(numero(v[i]), p.translate(0, p.dy < 28 ? 18 : -17), forte.copyWith(fontSize: 14));
      escrever(mesCurto(h[i].$1), Offset(p.dx, s.height - 9), apoio.copyWith(fontSize: 12.5));
    }
  }

  @override
  bool shouldRepaint(_Grafico o) => o.h != h;
}
