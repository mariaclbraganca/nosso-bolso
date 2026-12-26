import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:nosso_bolso_v3/core/cuidar/exames.dart';
import 'package:nosso_bolso_v3/core/cuidar/laudo_texto.dart';
import 'package:nosso_bolso_v3/core/cuidar/pdf_texto.dart';
import 'package:flutter_test/flutter_test.dart';

final _hoje = DateTime(2026, 7);

/// PDF antigo, sem compressão: cada linha numa posição, na ordem que vier.
Uint8List _pdfSimples(List<(int, int, String)> textos) {
  final c = 'BT /F1 10 Tf ${[for (final (x, y, t) in textos) '1 0 0 1 $x $y Tm (${t.replaceAll('(', r'\(').replaceAll(')', r'\)')}) Tj'].join(' ')} ET';
  return Uint8List.fromList(latin1.encode('%PDF-1.4\n1 0 obj <</Type /Catalog /Pages 2 0 R>> endobj\n2 0 obj <</Type /Pages /Kids [3 0 R] /Count 1 '
      '/Resources <</Font <</F1 5 0 R>> >> >> endobj\n3 0 obj <</Type /Page /Parent 2 0 R /Contents 4 0 R>> endobj\n4 0 obj <</Length ${c.length}>> stream\n$c\nendstream endobj\n'
      '5 0 obj <</Type /Font /Subtype /Type1 /BaseFont /Helvetica /Encoding /WinAnsiEncoding>> endobj\ntrailer <</Root 1 0 R>>'));
}

void main() {
  test('PDF de laboratório: valores, referências, data e o que ficou em dúvida', () {
    final texto = textoDoPdf(File('test/dados/laudo_inventado.pdf').readAsBytesSync());
    final l = lerLaudo(texto, _hoje);
    printOnFailure(texto);
    expect(l.data, DateTime(2026, 6, 10));
    expect({for (final e in l.itens.entries) e.key: e.value.valor},
        {'hemo': 12.4, 'ferr': 18.0, 'b12': 1010.0, 'vitd': 17.2, 'glic': 5.8, 'ldl': 142.0, 'crea': .8, 'pota': 4.3});
    expect((l.itens['ferr']!.de, l.itens['ferr']!.ate), (30, 300));
    expect((l.itens['vitd']!.de, l.itens['vitd']!.ate), (20, null));
    expect((l.itens['glic']!.de, l.itens['glic']!.ate), (null, 5.7));
    expect((l.itens['ldl']!.de, l.itens['ldl']!.ate), (null, 129));
    expect(l.duvidas, {'crea'}, reason: 'referência por sexo: a pessoa confere');
    expect(l.itens['b12']!.estado, Estado.alto);
  });

  test('PDF simples, com textos fora de ordem', () {
    final t = textoDoPdf(_pdfSimples([(300, 700, '34 ng/mL'), (50, 700, 'FERRITINA'), (420, 700, '30 a 300'), (50, 720, 'Coleta: 02/01/2026'), (50, 680, r'Calcio 9,3 mg/dL (8,6 a 10,2)')]));
    final l = lerLaudo(t, _hoje);
    expect(l.data, DateTime(2026, 1, 2));
    expect(l.itens['ferr']!.valor, 34);
    expect(l.itens['calc']!.referencia, '8,6 a 10,2');
    expect(l.duvidas, isEmpty);
  });

  test('protegido avisa, e sem texto volta vazio', () {
    final b = latin1.decode(_pdfSimples([(1, 1, 'x')])).replaceFirst('/Root 1 0 R', '/Root 1 0 R /Encrypt 9 0 R');
    expect(() => textoDoPdf(Uint8List.fromList(latin1.encode(b))), throwsA(isA<PdfProtegido>()));
    expect(textoDoPdf(Uint8List.fromList(utf8.encode('isto não é PDF'))).trim(), '');
    expect(lerLaudo('', _hoje).itens, isEmpty);
  });

  test('não confunde vizinhos, exame anterior nem unidade diferente', () {
    final l = lerLaudo('''
Data de Nascimento: 03/04/1970
Hemoglobina Glicada 6,1 % até 5,6 %
Concentração de Hemoglobina Corpuscular Média 33 g/dL
Colesterol VLDL 30 mg/dL
Creatinina urinária 90 mg/dL
Ferritina 45 ng/mL 30 a 300
Resultado anterior 12 ng/mL
Magnésio 0,82 mmol/L 0,66 a 1,07
''', _hoje);
    expect(l.itens.keys.toSet(), {'glic', 'ferr', 'magn'});
    expect(l.itens['ferr']!.valor, 45);
    expect(l.data, isNull, reason: 'nascimento não é data de coleta');
    expect(l.duvidas, contains('magn'), reason: 'a unidade não é a esperada');
  });

  test('a mesma coisa duas vezes com números diferentes vira dúvida', () {
    expect(lerLaudo('Ferritina 45 ng/mL 30 a 300\nPotássio 4 mEq/L 3,5 a 5,1\nFerritina 54 ng/mL 30 a 300', _hoje).duvidas, {'ferr'});
  });
}
