/// Descobre que letra é cada código das fontes de um PDF.
library;

import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'pdf_objetos.dart';

typedef Ver = Object? Function(Object?);
typedef Abrir = Uint8List Function(PdfStream);

class PdfFonte {
  PdfFonte(this.mapa, this.dois, this.larguras);
  final Map<int, String> mapa;
  final bool dois;
  final Map<int, double> larguras;

  static const _windows = {0x91: '‘', 0x92: '’', 0x93: '“', 0x94: '”', 0x95: '•', 0x96: '–', 0x97: '—', 0x80: '€'};
  Iterable<int> codigos(List<int> b) sync* {
    for (var i = 0; i < b.length; i += dois ? 2 : 1) {
      yield dois ? (b[i] << 8 | (i + 1 < b.length ? b[i + 1] : 0)) : b[i];
    }
  }

  String letra(int c) => mapa[c] ?? (dois ? '' : _windows[c] ?? String.fromCharCode(c));
  double largura(int c) => larguras[c] ?? (dois ? 1000 : 500);
}

String _utf16(List<int> b) => String.fromCharCodes([for (var i = 0; i + 1 < b.length; i += 2) b[i] << 8 | b[i + 1]]);
int _codigo(List<int> b) => b.fold(0, (t, x) => t << 8 | x);

Map<int, String> _paraLetras(Uint8List b) {
  final m = <int, String>{}, p = PdfParser(latin1.decode(b), b, 0), pilha = <Object?>[];
  while (true) {
    final o = p.objeto();
    if (o is PdfOperador) {
      if (o.nome.isEmpty) return m;
      if (o.nome == 'endbfchar') {
        for (var i = 0; i + 1 < pilha.length; i += 2) {
          if (pilha[i] case PdfTexto(bytes: final a)) if (pilha[i + 1] case PdfTexto(bytes: final z)) m[_codigo(a)] = _utf16(z);
        }
      } else if (o.nome == 'endbfrange') {
        for (var i = 0; i + 2 < pilha.length; i += 3) {
          final a = pilha[i], z = pilha[i + 1], d = pilha[i + 2];
          if (a is! PdfTexto || z is! PdfTexto) continue;
          final ini = _codigo(a.bytes), fim = min(_codigo(z.bytes), ini + 65535);
          for (var c = ini; c <= fim; c++) {
            if (d is PdfTexto) {
              final t = _utf16(d.bytes);
              if (t.isNotEmpty) m[c] = t.substring(0, t.length - 1) + String.fromCharCode(t.codeUnitAt(t.length - 1) + c - ini);
            } else if (d is List && c - ini < d.length && d[c - ini] is PdfTexto) {
              m[c] = _utf16((d[c - ini] as PdfTexto).bytes);
            }
          }
        }
      }
      pilha.clear();
    } else {
      pilha.add(o);
    }
  }
}

Map<String, Object?> dicDe(Object? v) => v is PdfStream ? v.dic : v is Map<String, Object?> ? v : const {};

PdfFonte lerFonte(Object? o, Ver ver, Abrir abrir) {
  final d = dicDe(ver(o)), uni = ver(d['ToUnicode']), dois = '${ver(d['Subtype'])}' == '/Type0', l = <int, double>{};
  if (dois) {
    final filhos = ver(d['DescendantFonts']), w = ver(dicDe(ver(filhos is List ? filhos.firstOrNull : null))['W']);
    if (w is List) {
      for (var i = 0; i + 1 < w.length;) {
        final a = ver(w[i]), z = ver(w[i + 1]);
        if (a is num && z is List) {
          for (final (n, x) in z.indexed) {
            l[a.toInt() + n] = (ver(x) as num? ?? 1000).toDouble();
          }
          i += 2;
        } else if (a is num && z is num && i + 2 < w.length && ver(w[i + 2]) is num) {
          for (var c = a.toInt(); c <= z && c < a + 65536; c++) {
            l[c] = (ver(w[i + 2]) as num).toDouble();
          }
          i += 3;
        } else {
          break;
        }
      }
    }
  } else {
    final w = ver(d['Widths']), a = ver(d['FirstChar']);
    if (w is List && a is num) {
      for (final (n, x) in w.indexed) {
        l[a.toInt() + n] = (ver(x) as num? ?? 500).toDouble();
      }
    }
  }
  final mapa = uni is PdfStream ? _paraLetras(abrir(uni)) : <int, String>{};
  final dif = ver(dicDe(ver(d['Encoding']))['Differences']);
  if (dif is List && mapa.isEmpty) {
    var c = 0;
    for (final x in dif) {
      x is num ? c = x.toInt() : mapa[c++] = _letraPorNome('$x'.substring(1));
    }
  }
  return PdfFonte(mapa, dois, l);
}

String _letraPorNome(String n) {
  const nomes = {'space': ' ', 'comma': ',', 'period': '.', 'colon': ':', 'slash': '/', 'hyphen': '-', 'percent': '%', 'parenleft': '(', 'parenright': ')', 'less': '<', 'greater': '>', 'mu': 'µ', 'equal': '='};
  const digitos = ['zero', 'one', 'two', 'three', 'four', 'five', 'six', 'seven', 'eight', 'nine'];
  const acentos = {'aacute': 'á', 'acircumflex': 'â', 'atilde': 'ã', 'agrave': 'à', 'eacute': 'é', 'ecircumflex': 'ê', 'iacute': 'í', 'oacute': 'ó', 'ocircumflex': 'ô', 'otilde': 'õ', 'uacute': 'ú', 'ccedilla': 'ç'};
  if (n.length == 1) return n;
  if (digitos.contains(n)) return '${digitos.indexOf(n)}';
  final baixo = acentos[n.toLowerCase()];
  if (baixo != null) return n[0] == n[0].toUpperCase() ? baixo.toUpperCase() : baixo;
  final u = RegExp(r'^uni([0-9A-F]{4})$').firstMatch(n);
  return nomes[n] ?? (u == null ? '' : String.fromCharCode(int.parse(u[1]!, radix: 16)));
}
