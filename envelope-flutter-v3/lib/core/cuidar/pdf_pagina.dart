/// Junta os pedaços de texto de uma página em linhas, pela posição no papel.
library;

import 'dart:convert';
import 'dart:math';
import 'pdf_fonte.dart';
import 'pdf_objetos.dart';

class _Pedaco {
  _Pedaco(this.x, this.y, this.fim, this.alto, this.texto);
  final double x, y, fim, alto;
  final String texto;
}

typedef _M = List<double>;
_M _vezes(_M a, _M b) => [
      a[0] * b[0] + a[1] * b[2], a[0] * b[1] + a[1] * b[3], a[2] * b[0] + a[3] * b[2],
      a[2] * b[1] + a[3] * b[3], a[4] * b[0] + a[5] * b[2] + b[4], a[4] * b[1] + a[5] * b[3] + b[5],
    ];

String textoDaPagina(String conteudo, Map<String, Object?> recursos, Ver ver, Abrir abrir) {
  final pedacos = <_Pedaco>[];
  _correr(conteudo, recursos, ver, abrir, const [1, 0, 0, 1, 0, 0], pedacos, 0);
  pedacos.sort((a, b) => b.y.compareTo(a.y));
  final linhas = <List<_Pedaco>>[];
  for (final p in pedacos) {
    final l = linhas.lastOrNull;
    l != null && (l.first.y - p.y).abs() < max(2, p.alto * .4) ? l.add(p) : linhas.add([p]);
  }
  return [
    for (final l in linhas)
      () {
        l.sort((a, b) => a.x.compareTo(b.x));
        final s = StringBuffer();
        double? fim;
        for (final p in l) {
          if (fim != null && p.x - fim > p.alto * .18) s.write(p.x - fim > p.alto * 1.5 ? '  ' : ' ');
          s.write(p.texto);
          fim = p.fim;
        }
        return s.toString();
      }(),
  ].join('\n');
}

void _correr(String t, Map<String, Object?> recursos, Ver ver, Abrir abrir, _M base, List<_Pedaco> saida, int nivel) {
  final fontes = dicDe(ver(recursos['Font'])), prontas = <String, PdfFonte>{}, xo = dicDe(ver(recursos['XObject']));
  final p = PdfParser(t, latin1.encode(t), 0), o = <Object?>[], salvos = <_M>[];
  var ctm = base, tm = [1.0, 0.0, 0.0, 1.0, 0.0, 0.0], lm = tm;
  var tam = 12.0, desce = 0.0, entre = 0.0, palavra = 0.0, escala = 1.0;
  PdfFonte? f;
  double n(int i) => i < o.length && o[i] is num ? (o[i] as num).toDouble() : 0;
  void mostrar(Object? x) {
    final fonte = f;
    if (x is! PdfTexto || fonte == null) return;
    final ini = _vezes(tm, ctm), s = StringBuffer();
    var anda = 0.0;
    for (final c in fonte.codigos(x.bytes)) {
      s.write(fonte.letra(c));
      anda += (fonte.largura(c) / 1000 * tam + entre + (c == 32 && !fonte.dois ? palavra : 0)) * escala;
    }
    tm = _vezes([1, 0, 0, 1, anda, 0], tm);
    final fim = _vezes(tm, ctm);
    if (s.toString().trim().isNotEmpty) saida.add(_Pedaco(ini[4], ini[5], fim[4], (tam * sqrt(ini[2] * ini[2] + ini[3] * ini[3])).abs(), '$s'));
  }

  void linha(double x, double y) => tm = lm = _vezes([1, 0, 0, 1, x, y], lm);
  while (true) {
    final x = p.objeto();
    if (x is! PdfOperador) {
      o.add(x);
      continue;
    }
    switch (x.nome) {
      case '':
        return;
      case 'q':
        salvos.add(ctm);
      case 'Q':
        if (salvos.isNotEmpty) ctm = salvos.removeLast();
      case 'cm':
        ctm = _vezes([for (var i = 0; i < 6; i++) n(i)], ctm);
      case 'BT':
        tm = lm = [1, 0, 0, 1, 0, 0];
      case 'Tm':
        tm = lm = [for (var i = 0; i < 6; i++) n(i)];
      case 'Td':
        linha(n(0), n(1));
      case 'TD':
        desce = -n(1);
        linha(n(0), n(1));
      case 'T*':
        linha(0, -desce);
      case 'TL':
        desce = n(0);
      case 'Tc':
        entre = n(0);
      case 'Tw':
        palavra = n(0);
      case 'Tz':
        escala = n(0) / 100;
      case 'Tf':
        final nome = '${o.firstOrNull}'.replaceFirst('/', '');
        f = prontas[nome] ??= lerFonte(fontes[nome], ver, abrir);
        tam = n(1);
      case 'Tj':
        mostrar(o.lastOrNull);
      case "'" || '"':
        linha(0, -desce);
        mostrar(o.lastOrNull);
      case 'TJ':
        for (final y in o.lastOrNull is List ? o.last as List : const []) {
          y is num ? tm = _vezes([1, 0, 0, 1, -y / 1000 * tam * escala, 0], tm) : mostrar(y);
        }
      case 'Do':
        final s = ver(xo['${o.firstOrNull}'.replaceFirst('/', '')]);
        if (s is PdfStream && '${ver(s.dic['Subtype'])}' == '/Form' && nivel < 6) {
          final m = ver(s.dic['Matrix']), r = dicDe(ver(s.dic['Resources']));
          _correr(latin1.decode(abrir(s)), r.isEmpty ? recursos : r, ver, abrir,
              m is List && m.length == 6 ? _vezes([for (final v in m) (v as num).toDouble()], ctm) : ctm, saida, nivel + 1);
        }
      case 'BI':
        final f = RegExp(r'\sEI\s').allMatches(t, p.p).firstOrNull;
        p.p = f?.end ?? t.length;
    }
    o.clear();
  }
}
