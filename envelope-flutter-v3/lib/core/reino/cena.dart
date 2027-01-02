/// A cena inteira da Vila num instante: onde está cada guardião e o que faz.
/// Um relógio só move todos; a tela só pinta o que está aqui.
library;

import 'dart:math';
import 'corrida.dart';
import 'ficha.dart';
import 'passeio.dart';
import 'pose.dart';

class VilaCena {
  VilaCena([Random? sorte]) : _r = sorte ?? Random() {
    for (final g in Guardiao.values) {
      final (x, y) = casaDoGuardiao(g);
      andantes[g] = Andante(g, x, y, _r.nextDouble() * 6);
    }
  }
  final Random _r;
  final andantes = <Guardiao, Andante>{};
  final poses = <Guardiao, Pose>{}, pernasDe = <Guardiao, List<double>>{};
  final _corridas = <Guardiao, Corrida>{}, _entrando = <Guardiao, double>{};

  /// Guardião que espera na porta enquanto o castelo abre.
  Guardiao? naPorta;

  /// Movimento reduzido: todos ficam no lugar.
  bool parado = false;
  double agora = 0;

  static const duracaoDaEntrada = 900.0;

  /// Manda o guardião de [f] correr até a porta. Devolve quanto tempo leva, em ms.
  double correrAte(Ficha f) {
    final e = andantes[f.guardiao]!, p = lugarDaFicha(f.id);
    naPorta = f.guardiao;
    _entrando.remove(f.guardiao);
    if (f.show) {
      final rota = rotaDoShow(e.x, e.y, p), dur = duracaoDoShow(Corrida(rota, 0, 1).comprimento);
      _corridas[f.guardiao] = Corrida(rota, agora, dur, show: true);
      return dur;
    }
    final para = (p.x + (p.direita ? -30 : 30), p.y + 12), dist = sqrt(pow(para.$1 - e.x, 2) + pow(para.$2 - e.y, 2));
    final dur = duracaoDaCorrida(dist);
    _corridas[f.guardiao] = Corrida([(e.x, e.y), para], agora, dur);
    return dur;
  }

  /// Começa as piruetas de entrada pela porta.
  void entrarGirandoAgora(Guardiao g) => _entrando[g] = agora;

  /// O castelo abriu (ou a pessoa pulou a entrada): cada um termina onde ia chegar.
  void soltar() {
    for (final a in _corridas.entries) {
      final (x, y) = a.value.fim;
      andantes[a.key]!
        ..x = x
        ..y = y;
    }
    _corridas.clear();
    _entrando.clear();
    naPorta = null;
  }

  bool correndo(Guardiao g) => _corridas[g] != null;

  /// Anda um quadro. [ms] é o tempo desde que a Vila abriu.
  void tique(double ms) {
    agora = ms;
    final todos = andantes.values;
    for (final e in todos) {
      final c = _corridas[e.g], entrou = _entrando[e.g];
      var o = const Pose();
      if (c != null) {
        final (pose, fim) = correr(e, c, ms);
        o = pose;
        if (fim) {
          _corridas.remove(e.g);
          e
            ..acena = ms
            ..espera = ms + 1200;
        }
      } else if (entrou != null) {
        o = entrarGirando(((ms - entrou) / duracaoDaEntrada).clamp(0.0, 1.0));
        e.ult = ms;
      } else if (!parado) {
        final acena = e.acena;
        if (acena != null && ms - acena < 900) {
          o = Pose(pulo: sin((ms - acena) / 150).abs() * 5);
          e.ult = ms;
        } else if (naPorta == e.g) {
          o = const Pose(pulo: 1);
          e.ult = ms;
        } else {
          o = passear(e, ms, todos, _r);
        }
      }
      poses[e.g] = o;
      pernasDe[e.g] = pernas(e, o);
    }
  }
}
