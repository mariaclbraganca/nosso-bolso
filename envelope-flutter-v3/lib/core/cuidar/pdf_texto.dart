/// Lê o texto de um PDF no próprio celular, sem mandar o arquivo a lugar nenhum.
/// Cobre os laudos gerados por computador; PDF escaneado não tem texto e volta vazio.
library;

import 'dart:convert';
import 'dart:io' show ZLibDecoder;
import 'dart:typed_data';
import 'pdf_objetos.dart';
import 'pdf_pagina.dart';

class PdfProtegido implements Exception {}

class _Leitor {
  _Leitor(this.bytes) : cru = latin1.decode(bytes);
  final Uint8List bytes;
  final String cru;
  final objetos = <int, Object?>{};

  Object? ver(Object? o) {
    var x = o, voltas = 0;
    while (x is PdfRef && voltas++ < 20) {
      x = objetos[x.n];
    }
    return x;
  }

  Map<String, Object?> dic(Object? o) {
    final v = ver(o);
    return v is PdfStream ? v.dic : v is Map<String, Object?> ? v : const {};
  }

  Uint8List abrir(PdfStream s) {
    var b = s.bytes;
    final f = ver(s.dic['Filter']);
    for (final nome in f is List ? f : [if (f != null) f]) {
      if ('$nome' != '/FlateDecode' && '$nome' != '/Fl') return Uint8List(0); // imagem
      b = Uint8List.fromList(_descomprimir(b));
      final p = ver(s.dic['DecodeParms']), parms = dic(p is List ? p.firstOrNull : p), pred = ver(parms['Predictor']);
      if (pred is num && pred >= 10) b = tirarPreditor(b, (ver(parms['Columns']) as num? ?? 1).toInt());
    }
    return b;
  }

  static List<int> _descomprimir(Uint8List b) {
    final saida = <int>[];
    final porta = ZLibDecoder().startChunkedConversion(ByteConversionSink.withCallback(saida.addAll));
    try {
      porta.add(b);
      porta.close();
    } catch (_) {/* fim cortado: vale o que já saiu */}
    return saida;
  }

  void carregar() {
    for (final m in RegExp(r'(\d+)\s+\d+\s+obj\b').allMatches(cru)) {
      try {
        final p = PdfParser(cru, bytes, m.end);
        objetos[int.parse(m[1]!)] = p.objeto(comStream: true, tamanho: (o) => o is num ? o.toInt() : null);
      } catch (_) {/* trecho binário que parecia objeto */}
    }
    for (final s in objetos.values.whereType<PdfStream>().where((s) => '${s.dic['Type']}' == '/ObjStm').toList()) {
      final b = abrir(s), t = latin1.decode(b), n = ver(s.dic['N']), ini = ver(s.dic['First']);
      if (n is! num || ini is! num) continue;
      final cab = PdfParser(t, b, 0);
      final pares = [for (var i = 0; i < n; i++) (cab.objeto() as num, cab.objeto() as num)];
      for (final (id, onde) in pares) {
        try {
          objetos[id.toInt()] = PdfParser(t, b, ini.toInt() + onde.toInt()).objeto();
        } catch (_) {/* objeto estragado: segue */}
      }
    }
  }
}

String textoDoPdf(Uint8List bytes) {
  final l = _Leitor(bytes);
  if (RegExp(r'/Encrypt\s+\d+\s+\d+\s+R').hasMatch(l.cru)) throw PdfProtegido();
  l.carregar();
  final saida = StringBuffer(), vistas = <Object?>{};

  void folha(Map<String, Object?> pagina, Object? recursos) {
    final c = l.ver(pagina['Contents']);
    final partes = [for (final x in c is List ? c : [c]) if (l.ver(x) case final PdfStream s) latin1.decode(l.abrir(s))];
    saida.writeln(textoDaPagina(partes.join('\n'), l.dic(recursos), l.ver, l.abrir));
  }

  void andar(Object? no, Object? recursos) {
    final d = l.dic(no);
    if (!vistas.add(d) || d.isEmpty) return;
    final r = d['Resources'] ?? recursos, filhos = l.ver(d['Kids']);
    if (filhos is! List) return folha(d, r);
    for (final k in filhos) {
      andar(k, r);
    }
  }

  final raiz = l.objetos.values.whereType<Map<String, Object?>>().where((d) => '${d['Type']}' == '/Catalog').lastOrNull;
  if (raiz != null) andar(raiz['Pages'], null);
  return saida.toString();
}
