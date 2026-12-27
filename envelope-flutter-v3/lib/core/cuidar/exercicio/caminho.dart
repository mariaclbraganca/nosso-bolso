/// O caminho do passeio, lido do arquivo que só existe neste celular.
library;

import 'dart:math' as math;

typedef Ponto = ({int t, double lat, double lon});

/// Quanto do começo e do fim nunca é desenhado: não mostra onde a pessoa mora.
const metrosEscondidos = 200.0;

/// Mais rápido que isso (em metros por segundo) é erro do sinal, não a pessoa.
const _saltoAndando = 5.0, _saltoDeBike = 20.0;

class Caminho {
  const Caminho(this.trechos, {this.bike = false});

  /// "tempo,latitude,longitude" por linha; "pausa" separa os trechos.
  factory Caminho.ler(String texto, {bool bike = false}) {
    final l = <List<Ponto>>[[]];
    for (final linha in texto.split('\n')) {
      if (linha.trim() == 'pausa') {
        l.add([]);
        continue;
      }
      final p = linha.split(',');
      if (p.length != 3) continue;
      final t = int.tryParse(p[0]), lat = double.tryParse(p[1]), lon = double.tryParse(p[2]);
      if (t == null || lat == null || lon == null) continue;
      final antes = l.last.lastOrNull;
      if (antes != null) {
        final s = (t - antes.t) / 1000;
        if (s <= 0 || entre(antes, (t: t, lat: lat, lon: lon)) / s > (bike ? _saltoDeBike : _saltoAndando)) continue;
      }
      l.last.add((t: t, lat: lat, lon: lon));
    }
    return Caminho([for (final x in l) if (x.length > 1) x], bike: bike);
  }
  final List<List<Ponto>> trechos;
  final bool bike;

  bool get vazio => trechos.isEmpty;

  /// Metros andados.
  double get metros => trechos.fold(0, (s, l) => s + _soma(l));

  /// Segundos em movimento: parada no sinal não conta.
  int get andando {
    var s = 0.0;
    for (final l in trechos) {
      for (var i = 1; i < l.length; i++) {
        final dt = (l[i].t - l[i - 1].t) / 1000;
        if (entre(l[i - 1], l[i]) / dt >= .5) s += dt;
      }
    }
    return s.round();
  }

  /// Km/h em movimento; null quando ainda é pouco para dizer.
  double? get velocidade => metros < 100 || andando < 30 ? null : metros / andando * 3.6;

  /// Pontos de 0 a 1 para desenhar, sem o começo nem o fim. Vazio se for curto demais.
  List<List<({double x, double y})>> get desenho {
    final total = metros;
    if (total < metrosEscondidos * 2 + 200) return const [];
    var ate = 0.0;
    final visivel = <List<Ponto>>[], casa = trechos.first.first, fim = trechos.last.last;
    for (final l in trechos) {
      final v = <Ponto>[];
      for (var i = 0; i < l.length; i++) {
        if (i > 0) ate += entre(l[i - 1], l[i]);
        // Também some o que passa perto da saída ou da chegada no meio do passeio.
        final mostra = ate >= metrosEscondidos && ate <= total - metrosEscondidos && entre(casa, l[i]) >= metrosEscondidos && entre(fim, l[i]) >= metrosEscondidos;
        if (mostra) {
          v.add(l[i]);
        } else if (v.isNotEmpty) {
          visivel.add([...v]);
          v.clear();
        }
      }
      if (v.length > 1) visivel.add(v);
    }
    visivel.removeWhere((l) => l.length < 2);
    if (visivel.isEmpty) return const [];
    final todos = visivel.expand((l) => l), k = math.cos(casa.lat * math.pi / 180);
    final x0 = todos.map((p) => p.lon * k).reduce(math.min), x1 = todos.map((p) => p.lon * k).reduce(math.max);
    final y0 = todos.map((p) => p.lat).reduce(math.min), y1 = todos.map((p) => p.lat).reduce(math.max);
    final lado = math.max(math.max(x1 - x0, y1 - y0), 1e-9), dx = (lado - (x1 - x0)) / 2, dy = (lado - (y1 - y0)) / 2;
    return [for (final l in visivel) [for (final p in l) (x: (p.lon * k - x0 + dx) / lado, y: 1 - (p.lat - y0 + dy) / lado)]];
  }

  static double _soma(List<Ponto> l) {
    var s = 0.0;
    for (var i = 1; i < l.length; i++) {
      s += entre(l[i - 1], l[i]);
    }
    return s;
  }

  /// Metros entre dois pontos.
  static double entre(Ponto a, Ponto b) {
    const r = 6371000.0, g = math.pi / 180;
    final dLat = (b.lat - a.lat) * g, dLon = (b.lon - a.lon) * g;
    final h = math.pow(math.sin(dLat / 2), 2) + math.cos(a.lat * g) * math.cos(b.lat * g) * math.pow(math.sin(dLon / 2), 2);
    return 2 * r * math.asin(math.sqrt(math.min(1, h.toDouble())));
  }
}

/// "850 metros", "3,2 km".
String distanciaDita(double metros) => metros < 1000 ? '${(metros / 10).round() * 10} metros' : '${(metros / 1000).toStringAsFixed(1).replaceAll('.', ',')} km';
