part of 'desenho.dart';

final _tintaTijolo = ui.Paint()
  ..style = ui.PaintingStyle.stroke
  ..strokeWidth = .7
  ..color = const ui.Color(0x1A000000);

Float64List _m4(List? m) {
  final v = Float64List(16)
    ..[0] = 1
    ..[5] = 1
    ..[10] = 1
    ..[15] = 1;
  if (m == null) return v;
  double n(int i) => (m[i] as num).toDouble();
  return v
    ..[0] = n(0)
    ..[1] = n(1)
    ..[4] = n(2)
    ..[5] = n(3)
    ..[12] = n(4)
    ..[13] = n(5);
}

double _escala(List? m) => m == null ? 1 : math.sqrt(((m[0] as num) * (m[3] as num) - (m[1] as num) * (m[2] as num)).abs().toDouble());

Float64List _vezes(Float64List a, double w, double h, double x, double y) => Float64List.fromList(a)
  ..[0] = a[0] * w
  ..[1] = a[1] * w
  ..[4] = a[4] * h
  ..[5] = a[5] * h
  ..[12] = a[0] * x + a[4] * y + a[12]
  ..[13] = a[1] * x + a[5] * y + a[13];

/// Tinta de um traço: cor lisa ou degradê. No degradê pela caixa da forma, a
/// matriz leva o quadrado de 1 por 1 até a caixa e depois ao lugar no mapa.
ui.Paint? _tinta(List? t, ui.Path local, List? m) {
  if (t == null || t[0] is String && (t[0] as String).startsWith('p')) return null;
  if (t[0] is num) return ui.Paint()..color = ui.Color((t[0] as num).toInt());
  final g = t[1] as Map<String, dynamic>, alfa = (t[2] as num).toDouble(), v = [for (final n in g['v'] as List) (n as num).toDouble()];
  final paradas = g['s'] as List, cx = local.getBounds();
  final cores = [for (final s in paradas) ui.Color((s[1] as num).toInt())].map((c) => c.withValues(alpha: c.a * alfa)).toList();
  if (g['u'] != 1 && (cx.width < .01 || cx.height < .01)) return ui.Paint()..color = cores[cores.length ~/ 2];
  final pontos = [for (final s in paradas) (s[0] as num).toDouble()];
  final mat = g['u'] == 1 ? _m4(m) : _vezes(_m4(m), cx.width, cx.height, cx.left, cx.top);
  return ui.Paint()
    ..shader = g['t'] == 'l'
        ? ui.Gradient.linear(ui.Offset(v[0], v[1]), ui.Offset(v[2], v[3]), cores, pontos, ui.TileMode.clamp, mat)
        : ui.Gradient.radial(ui.Offset(v[0], v[1]), v[2], cores, pontos, ui.TileMode.clamp, mat);
}

ui.Path _tracejar(ui.Path p, List<double> passo) {
  final fora = ui.Path();
  for (final m in p.computeMetrics()) {
    var d = 0.0, i = 0;
    while (d < m.length) {
      final ate = d + passo[i % passo.length];
      if (i.isEven) fora.addPath(m.extractPath(d, math.min(ate, m.length)), ui.Offset.zero);
      d = ate;
      i++;
    }
  }
  return fora;
}

/// Tijolos: repete o desenho pequeno por toda a forma, já no lugar do mapa.
ui.Path _tijolos(List padrao, ui.Rect cx, Float64List m) {
  final w = (padrao[0] as num).toDouble(), h = (padrao[1] as num).toDouble(), peca = caminhoSvg(padrao[4] as String), tudo = ui.Path();
  for (var y = (cx.top / h).floor() * h; y < cx.bottom; y += h) {
    for (var x = (cx.left / w).floor() * w; x < cx.right; x += w) {
      tudo.addPath(peca, ui.Offset(x, y));
    }
  }
  return tudo.transform(m);
}

Traco _traco(Map<String, dynamic> o, List<ui.Path> clips, Map<String, dynamic> padroes) {
  final tipo = o['k'] as String?, atraso = ((o['dl'] ?? 0) as num).toDouble(), perna = o['leg'] as int?;
  final recorte = o['cl'] == null ? null : clips[o['cl'] as int];
  if (o['t'] != null) {
    final tp = TextPainter(
      text: TextSpan(
        text: o['t'] as String,
        style: NBText.rotulo.copyWith(fontSize: (o['z'] as num).toDouble(), height: 1, fontWeight: (o['w'] as num) >= 700 ? FontWeight.w800 : FontWeight.w500, color: ui.Color((o['f'] as num).toInt())),
      ),
      textDirection: ui.TextDirection.ltr,
    )..layout();
    final x = (o['x'] as num).toDouble() - (o['an'] == 'middle' ? tp.width / 2 : 0);
    final em = ui.Offset(x, (o['y'] as num).toDouble() - tp.computeDistanceToActualBaseline(ui.TextBaseline.alphabetic));
    return Traco._(null, null, null, recorte, tipo, atraso, perna, tp, em, null);
  }
  final m = o['m'] as List?, local = caminhoSvg(o['d'] as String), mat = _m4(m), f = o['f'] as List?, s = o['s'] as List?;
  var caminho = local.transform(mat);
  final cheio = _tinta(f, local, m), linha = _tinta(s, local, m);
  linha
    ?..style = ui.PaintingStyle.stroke
    ..strokeWidth = (o['sw'] as num).toDouble() * _escala(m)
    ..strokeCap = o['cap'] == 1 ? ui.StrokeCap.round : ui.StrokeCap.butt
    ..strokeJoin = o['cap'] == 1 ? ui.StrokeJoin.round : ui.StrokeJoin.miter;
  final nome = f != null && f[0] is String && (f[0] as String).startsWith('p') ? (f[0] as String).substring(1) : null;
  final tijolo = nome == null || padroes[nome] == null ? null : _tijolos(padroes[nome] as List, local.getBounds(), mat);
  if (o['dash'] != null && cheio == null) caminho = _tracejar(caminho, [for (final n in o['dash'] as List) (n as num).toDouble() * _escala(m)]);
  return Traco._(caminho, cheio, linha, recorte, tipo, atraso, perna, null, ui.Offset.zero, tijolo);
}
