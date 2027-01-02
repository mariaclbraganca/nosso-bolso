import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/core/reino/corrida.dart';
import 'package:nosso_bolso_v3/core/reino/ficha.dart';
import 'package:nosso_bolso_v3/core/reino/gestos.dart';
import 'package:nosso_bolso_v3/core/reino/mapa.dart';
import 'package:nosso_bolso_v3/core/reino/passeio.dart';
import 'package:nosso_bolso_v3/core/reino/pose.dart';

List<Andante> _todos() => [
      for (final g in Guardiao.values)
        if (casaDoGuardiao(g) case (final x, final y)) Andante(g, x, y, g.index * .9),
    ];

bool _finita(Pose o) => [o.pulo, o.gira, o.sx, o.sy, o.dx, o.dy, o.alfa, o.fxX, o.fxY, o.fxA, o.fxT, o.aura, o.auraA].every((v) => v.isFinite);

void main() {
  group('cadastro da Vila', () {
    test('cada castelo tem nome, guardião e um id só seu', () {
      expect(fichasDoReino.map((f) => f.id).toSet().length, fichasDoReino.length);
      for (final f in fichasDoReino) {
        expect(f.nome, isNotEmpty);
        expect(guardioes[f.guardiao], isNotNull);
      }
    });

    test('todo guardião mora ao lado de um castelo', () {
      for (final g in Guardiao.values) {
        expect(casteloDoGuardiao(g), greaterThanOrEqualTo(0), reason: g.name);
      }
      expect(fichasDoReino[casteloDoGuardiao(Guardiao.geronimo)].id, 'lazer');
      expect(fichasDoReino[casteloDoGuardiao(Guardiao.happy)].id, 'guia');
      expect(fichasDoReino.first.guardiao, Guardiao.geronimo);
    });
  });

  group('mapa', () {
    test('castelo nunca muda de lugar quando a Vila cresce', () {
      final antes = [for (var i = 0; i < 8; i++) (lugar(i).x, lugar(i).y)];
      expect([for (var i = 0; i < 8; i++) (lugar(i).x, lugar(i).y)], antes);
      expect(alturaDoMapa(50), greaterThan(alturaDoMapa(8)));
      expect(lugaresNoMapa(8), 9);
      expect(lugaresNoMapa(12), 13);
    });

    test('dois castelos não ocupam o mesmo lugar', () {
      final vistos = {for (var i = 0; i < 40; i++) '${lugar(i).x},${lugar(i).y}'};
      expect(vistos.length, 40);
    });
  });

  group('passeio', () {
    test('em 5 minutos ninguém fica na frente do outro nem sai do mapa', () {
      final todos = _todos(), r = Random(7), cenas = <Guardiao, int>{};
      final andou = {for (final e in todos) e.g: 0.0};
      for (var ms = 0.0; ms < 300000; ms += 16) {
        for (final e in todos) {
          final x0 = e.x, y0 = e.y, antes = e.truque;
          final o = passear(e, ms, todos, r);
          expect(_finita(o), isTrue);
          pernas(e, o);
          andou[e.g] = andou[e.g]! + sqrt(pow(e.x - x0, 2) + pow(e.y - y0, 2));
          if (antes == null && e.emCena) cenas[e.g] = (cenas[e.g] ?? 0) + 1;
          expect(e.x, inInclusiveRange(20, 370));
        }
        for (var i = 0; i < todos.length; i++) {
          for (var k = i + 1; k < todos.length; k++) {
            final a = todos[i], b = todos[k];
            final d = sqrt(pow((a.ax! - b.ax!) / 52, 2) + pow((a.ay! - b.ay!) / 50, 2));
            expect(d, greaterThanOrEqualTo(1), reason: '${a.g.name} e ${b.g.name} em $ms');
          }
        }
      }
      for (final e in todos) {
        expect(andou[e.g], greaterThan(200), reason: '${e.g.name} ficou parado');
        if (e.g != Guardiao.geronimo) expect(cenas[e.g] ?? 0, greaterThan(0), reason: '${e.g.name} não fez a cena');
      }
    });

    test('o Geronimo anda bem mais que os outros', () {
      final todos = _todos(), r = Random(3), andou = {for (final e in todos) e.g: 0.0};
      for (var ms = 0.0; ms < 120000; ms += 16) {
        for (final e in todos) {
          final x0 = e.x, y0 = e.y;
          pernas(e, passear(e, ms, todos, r));
          andou[e.g] = andou[e.g]! + sqrt(pow(e.x - x0, 2) + pow(e.y - y0, 2));
        }
      }
      final outros = andou.entries.where((a) => a.key != Guardiao.geronimo).map((a) => a.value).reduce(max);
      expect(andou[Guardiao.geronimo], greaterThan(outros * 2));
    });
  });

  group('cenas', () {
    test('toda cena dá números válidos do começo ao fim', () {
      for (final g in duracaoDoGesto.keys) {
        for (var p = 0.0; p <= 1; p += .01) {
          expect(_finita(gesto(g, p, x: 100, y: 500, casaX: 164)), isTrue, reason: '${g.name} em $p');
        }
      }
    });

    test('a Raposinha come a maçã em quatro mordidas e sobra o talo', () {
      expect(maca(8, -20, 0).length, lessThan(maca(8, -20, 3).length));
      expect(maca(8, -20, 4).length, 3);
      expect(gesto(Guardiao.raposa, .07, x: 0, y: 0, casaX: 0).fx, 'nhac!');
      expect(gesto(Guardiao.raposa, .9, x: 0, y: 0, casaX: 0).fx, contains('Hummm'));
    });

    test('o Ultrax conta a corda até 6 e o peso até 3', () {
      expect(gesto(Guardiao.ultrax, .01, x: 0, y: 0, casaX: 0).fx, '1');
      expect(gesto(Guardiao.ultrax, .47, x: 0, y: 0, casaX: 0).fx, '6');
      expect(gesto(Guardiao.ultrax, .9, x: 0, y: 0, casaX: 0).fx, '3');
    });
  });

  group('entrada no Salão Encantado', () {
    test('o Geronimo vai pela estrada, contorna a rotatória e chega à porta', () {
      final (x, y) = casaDoGuardiao(Guardiao.geronimo);
      final e = Andante(Guardiao.geronimo, x, y, 0), porta = lugar(0);
      final c = Corrida(rotaDoShow(x, y, porta), 0, 0, show: true);
      expect(c.pontos.length, 6);
      final dur = duracaoDoShow(c.comprimento), corrida = Corrida(c.pontos, 0, dur, show: true);
      expect(dur, inInclusiveRange(1100, 3600));
      var acabou = false, giro = 0.0;
      for (var ms = 0.0; ms <= dur; ms += 16) {
        final (o, fim) = correr(e, corrida, ms);
        expect(_finita(o), isTrue);
        giro = max(giro, o.gira.abs());
        acabou = fim;
      }
      final (_, fim) = correr(e, corrida, dur);
      expect(acabou || fim, isTrue);
      expect(e.x, closeTo(porta.x, .01));
      expect(e.y, closeTo(porta.y + 10, .01));
      expect(giro, greaterThan(720), reason: 'várias cambalhotas no caminho');
    });

    test('entra pela porta dando três piruetas e some lá dentro', () {
      expect(entrarGirando(1).gira, 1080);
      expect(entrarGirando(1).alfa, 0);
      expect(entrarGirando(.5).alfa, 1);
    });
  });
}
