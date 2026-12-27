import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/core/cuidar/exercicio/caminhada.dart';
import 'package:nosso_bolso_v3/core/cuidar/exercicio/caminho.dart';
import 'package:nosso_bolso_v3/core/cuidar/exercicio/passeio.dart';
import 'package:nosso_bolso_v3/core/cuidar/exercicio/semana_treino.dart';

/// Uma linha reta para o norte: 1 ponto a cada 5 s, [passo] metros por ponto.
String _reta(int n, {double passo = 20, double lat0 = 10, int t0 = 0}) => [for (var i = 0; i < n; i++) '${(t0 + i * 5) * 1000},${lat0 + i * passo / 111195},20.0'].join('\n');


void main() {
  test('distância e velocidade; parada e salto do sinal não contam', () {
    final c = Caminho.ler(_reta(101), bike: true);
    expect(c.metros, closeTo(2000, 5));
    expect(c.velocidade, closeTo(14.4, .1));
    final parou = Caminho.ler('${_reta(101)}\n${1000 * (500 + 600)},${10 + 2001 / 111195},20.0', bike: true);
    expect(parou.andando, closeTo(500, 2)); // 10 minutos no mesmo lugar
    expect(Caminho.ler('${_reta(50)}\n${1000 * 250},11.0,20.0\n').metros, closeTo(980, 5)); // 100 km em 5 s
    expect(Caminho.ler('lixo\n1,2\n,,\n').vazio, true);
    expect(distanciaDita(846), '850 metros');
    expect(distanciaDita(3240), '3,2 km');
  });

  test('a pausa não vira distância', () {
    final c = Caminho.ler('${_reta(20)}\npausa\n${_reta(20, lat0: 10.05, t0: 900)}', bike: true);
    expect(c.trechos.length, 2);
    expect(c.metros, closeTo(760, 5));
  });

  test('o desenho nunca mostra perto de onde saiu nem de onde chegou', () {
    expect(Caminho.ler(_reta(25), bike: true).desenho, isEmpty); // 480 m
    final ida = _reta(101), c = Caminho.ler(ida, bike: true);
    final n = c.desenho.expand((l) => l).length;
    expect(n, closeTo(81, 2)); // 2000 m menos 200 de cada lado
    for (final p in c.desenho.expand((l) => l)) {
      expect(p.x >= 0 && p.x <= 1 && p.y >= 0 && p.y <= 1, true);
    }
    // Passou de novo pela porta de casa no meio: esse pedaço também some.
    final volta = [for (var i = 0; i <= 100; i++) '${(505 + i * 5) * 1000},${10 + (100 - i) * 20 / 111195},20.0'].join('\n');
    final denovo = [for (var i = 0; i <= 100; i++) '${(1010 + i * 5) * 1000},${10 + i * 20 / 111195},20.0'].join('\n');
    expect(Caminho.ler('$ida\n$volta\n$denovo', bike: true).desenho.length, greaterThan(1));
  });

  test('os jeitos: rápido e devagar, reparar, e a volta sempre avisada', () {
    final h = DateTime(2026, 5, 4, 9);
    String f(String modo, int s, {int min = 20}) => falaDaCaminhada(Caminhada(de: h, minutos: min, modo: modo), h.add(Duration(seconds: s)));
    expect(f('ritmo', 10), startsWith('Comece devagar'));
    expect(f('ritmo', 130), maisRapido);
    expect(f('ritmo', 300), maisDevagar);
    expect(f('ritmo', 600), falaVolta);
    expect(f('ritmo', 700), isNot(falaVolta));
    expect(f('olhar', 70), reparar.first);
    expect(f('passeio', 900), falaVolta);
    for (final modo in modosDePasseio.keys) {
      for (final min in [5, 10, 20, 45, 60]) {
        final l = trocasDoModo(modo, min * 60);
        expect(l.length <= 26, true, reason: '$modo $min ${l.length}');
        expect(l.every((x) => x.$1 < min * 60 - 20), true);
      }
    }
  });

  test('recebido: entra uma vez, e não dobra se eu também anotei', () {
    final d = {'id': 'p1', 'min': 30, 'bike': true, 'dia': '2030-01-01'};
    final novo = passeioRecebido([], d, 'Bia')!;
    expect([novo['p'], novo['min'], novo['de']], ['bicicleta', 30, 'Bia']);
    expect(passeioRecebido([novo], d, 'Bia'), null);
    expect(passeioRecebido([{'p': 'bicicleta', 'min': 32, 'quem': true}], d, 'Bia'), null);
    expect(passeioRecebido([{'p': 'bicicleta', 'min': 32}], d, 'Bia'), isNotNull); // foi outro, sem a família
    expect(passeioRecebido([], {...d, 'min': 0}, 'Bia'), null);
  });

  test('resumo do mês', () {
    final h = DateTime(2026, 5, 20);
    final r = ResumoPasseios([
      TreinoFeito(DateTime(2026, 4, 30), {'p': 'bicicleta', 'min': 99}),
      for (var i = 1; i < 12; i++) TreinoFeito(DateTime(2026, 5, i), {'p': 'bicicleta', 'min': i == 3 ? 45 : 10, 'lugar': i.isEven ? 'Parque' : ''}),
      TreinoFeito(DateTime(2026, 5, 2), {'p': 'yoga', 'min': 20}),
    ], h, conferida: DateTime(2026, 5, 1));
    expect([r.doMes.length, r.minutos, r.maior, r.lugar, r.pedaladas, r.conferirBike], [11, 145, 45, 'Parque', 10, true]);
    expect([tempoDito(45), tempoDito(120), tempoDito(125)], ['45 minutos', '2h', '2h05']);
    expect(mensagemDeSaida(DateTime(2026, 5, 4, 23, 45), 30, bike: true), 'Saí para pedalar. Volto perto das 0h25.');
  });

}
