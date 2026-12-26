/// Os tipos básicos de um PDF: número, nome, texto, lista, dicionário e stream.
library;

import 'dart:typed_data';

class PdfRef {
  const PdfRef(this.n);
  final int n;
}

class PdfNome {
  const PdfNome(this.nome);
  final String nome;
  @override
  String toString() => '/$nome';
}

/// Texto cru, em bytes: quem decide as letras é a fonte.
class PdfTexto {
  const PdfTexto(this.bytes);
  final List<int> bytes;
}

class PdfOperador {
  const PdfOperador(this.nome);
  final String nome;
}

class PdfStream {
  const PdfStream(this.dic, this.bytes);
  final Map<String, Object?> dic;
  final Uint8List bytes;
}

class PdfParser {
  PdfParser(this.t, this.b, this.p);
  final String t;
  final Uint8List b;
  int p;

  static const _branco = ' \n\r\t\f\x00', _corta = ' \n\r\t\f\x00()<>[]{}/%';
  bool get fim => p >= t.length;

  void _pular() {
    while (!fim) {
      if (_branco.contains(t[p])) {
        p++;
      } else if (t[p] == '%') {
        while (!fim && t[p] != '\n' && t[p] != '\r') {
          p++;
        }
      } else {
        return;
      }
    }
  }

  String _palavra() {
    final i = p;
    while (!fim && !_corta.contains(t[p])) {
      p++;
    }
    return t.substring(i, p);
  }

  /// O próximo valor; [PdfOperador] vazio no fim.
  Object? objeto({bool comStream = false, int? Function(Object?)? tamanho}) {
    _pular();
    if (fim) return const PdfOperador('');
    final c = t[p];
    if (c == '/') {
      p++;
      return PdfNome(_palavra().replaceAllMapped(RegExp('#([0-9A-Fa-f]{2})'), (m) => String.fromCharCode(int.parse(m[1]!, radix: 16))));
    }
    if (c == '(') return _texto();
    if (t.startsWith('<<', p)) {
      p += 2;
      final d = <String, Object?>{};
      while (true) {
        _pular();
        if (fim || t.startsWith('>>', p)) break;
        final k = objeto();
        if (k is! PdfNome) throw const FormatException('dicionário');
        d[k.nome] = objeto();
      }
      p += 2;
      return comStream ? _stream(d, tamanho) : d;
    }
    if (c == '<') {
      final f = t.indexOf('>', p);
      if (f < 0) throw const FormatException('hex');
      var h = t.substring(p + 1, f).replaceAll(RegExp('[^0-9A-Fa-f]'), '');
      if (h.length.isOdd) h += '0';
      p = f + 1;
      return PdfTexto([for (var i = 0; i < h.length; i += 2) int.parse(h.substring(i, i + 2), radix: 16)]);
    }
    if (c == '[') {
      p++;
      final l = <Object?>[];
      while (true) {
        _pular();
        if (fim || t[p] == ']') break;
        l.add(objeto());
      }
      p++;
      return l;
    }
    final w = _palavra();
    if (w.isEmpty) {
      p++;
      return PdfOperador(c);
    }
    final n = num.tryParse(w);
    if (n == null) return w == 'null' ? null : w == 'true' ? true : w == 'false' ? false : PdfOperador(w);
    if (n is int && n >= 0) {
      final m = RegExp(r'\s+\d+\s+R(?![A-Za-z])').matchAsPrefix(t, p);
      if (m != null) {
        p = m.end;
        return PdfRef(n);
      }
    }
    return n;
  }

  PdfTexto _texto() {
    final s = <int>[];
    var nivel = 1;
    p++;
    while (!fim) {
      final c = t[p++];
      if (c == r'\') {
        if (fim) break;
        final e = t[p++], o = '01234567'.contains(e) ? RegExp('[0-7]{1,3}').matchAsPrefix(t, p - 1) : null;
        if (o != null) {
          s.add(int.parse(o[0]!, radix: 8) & 255);
          p = o.end;
        } else if (e == '\r') {
          if (!fim && t[p] == '\n') p++;
        } else if (e != '\n') {
          s.add(const {'n': 10, 'r': 13, 't': 9, 'b': 8, 'f': 12}[e] ?? e.codeUnitAt(0));
        }
        continue;
      }
      if (c == '(') nivel++;
      if (c == ')' && --nivel == 0) break;
      s.add(c.codeUnitAt(0));
    }
    return PdfTexto(s);
  }

  Object _stream(Map<String, Object?> d, int? Function(Object?)? tamanho) {
    _pular();
    if (!t.startsWith('stream', p)) return d;
    p += 6;
    if (t.startsWith('\r\n', p)) {
      p += 2;
    } else if (!fim && (t[p] == '\n' || t[p] == '\r')) {
      p++;
    }
    final n = tamanho?.call(d['Length']);
    var f = n != null && p + n <= t.length && t.startsWith(RegExp(r'\s*endstream'), p + n) ? p + n : t.indexOf('endstream', p);
    if (f < 0) f = t.length;
    return PdfStream(d, Uint8List.sublistView(b, p, f));
  }
}

/// Desfaz o preditor PNG, usado nas tabelas internas.
Uint8List tirarPreditor(Uint8List b, int colunas) {
  final linhas = b.length ~/ (colunas + 1), s = Uint8List(linhas * colunas);
  for (var y = 0; y < linhas; y++) {
    final tipo = b[y * (colunas + 1)];
    for (var x = 0; x < colunas; x++) {
      final v = b[y * (colunas + 1) + 1 + x], a = x > 0 ? s[y * colunas + x - 1] : 0, c = y > 0 ? s[(y - 1) * colunas + x] : 0;
      s[y * colunas + x] = (v + switch (tipo) { 1 => a, 2 => c, 3 => (a + c) ~/ 2, _ => 0 }) & 255;
    }
  }
  return s;
}
