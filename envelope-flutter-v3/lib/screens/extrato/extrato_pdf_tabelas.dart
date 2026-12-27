part of 'extrato_pdf.dart';

pw.Page _paginasTabelas(_DadosPdf d) {
  final fmt = d.fmt, mesLabel = d.mesLabel, totalReceita = d.totalReceita, totalDespesa = d.totalDespesa, totalAbast = d.totalAbast;
  final rowsReceita = d.rows.where((t) => t['tipo'] == 'receita').toList();
  final rowsDespesa = d.rows.where((t) => t['tipo'] == 'despesa').toList();
  final rowsAbast = d.rows.where((t) => t['tipo'] == 'abastecimento').toList();
  return pw.MultiPage(
    pageFormat: PdfPageFormat.a4,
    margin: const pw.EdgeInsets.fromLTRB(40, 40, 40, 32),
    build: (ctx) => [
      pw.Text('Detalhamento das transações', style: pw.TextStyle(
        fontSize: 14, fontWeight: pw.FontWeight.bold,
      )),
      pw.Text(mesLabel, style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600)),
      pw.SizedBox(height: 20),
      if (rowsReceita.isNotEmpty) ...[
        _secHeader('Receitas', fmt.format(totalReceita), const PdfColor.fromInt(0xFF2E7D32)),
        pw.SizedBox(height: 6),
        _tabela(rowsReceita, fmt, mostrarEnvelope: false),
        pw.SizedBox(height: 20),
      ],
      if (rowsAbast.isNotEmpty) ...[
        _secHeader('Aportes em categorias', fmt.format(totalAbast), const PdfColor.fromInt(0xFF1565C0)),
        pw.SizedBox(height: 6),
        _tabela(rowsAbast, fmt, mostrarEnvelope: true),
        pw.SizedBox(height: 20),
      ],
      if (rowsDespesa.isNotEmpty) ...[
        _secHeader('Despesas', fmt.format(totalDespesa), const PdfColor.fromInt(0xFFC62828)),
        pw.SizedBox(height: 6),
        _tabela(rowsDespesa, fmt, mostrarEnvelope: true),
        pw.SizedBox(height: 8),
        pw.Row(mainAxisAlignment: pw.MainAxisAlignment.end, children: [
          pw.Text('Total despesas: ${fmt.format(totalDespesa)}',
              style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
        ]),
      ],
    ],
  );
}

pw.Widget _secHeader(String titulo, String total, PdfColor cor) =>
    pw.Container(
      width: double.infinity,
      decoration: pw.BoxDecoration(color: cor.shade(0.08), borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4))),
      // Borda de um lado só e canto redondo não podem estar na mesma caixa.
      child: pw.Container(
        padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: pw.BoxDecoration(border: pw.Border(left: pw.BorderSide(color: cor, width: 3))),
        child: pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
        pw.Text(titulo, style: pw.TextStyle(
          fontSize: 11, fontWeight: pw.FontWeight.bold, color: cor,
        )),
        pw.Text(total, style: pw.TextStyle(
          fontSize: 11, fontWeight: pw.FontWeight.bold, color: cor,
        )),
      ]),
      ),
    );

pw.Widget _tabela(
  List<Map<String, dynamic>> rows,
  NumberFormat fmt, {
  required bool mostrarEnvelope,
}) {
  final headers = mostrarEnvelope
      ? ['Data', 'Descricao', 'Categoria', 'Valor']
      : ['Data', 'Descricao', 'Valor'];
  final widths = mostrarEnvelope
      ? {0: const pw.FixedColumnWidth(64), 1: const pw.FlexColumnWidth(3),
         2: const pw.FlexColumnWidth(2), 3: const pw.FixedColumnWidth(80)}
      : {0: const pw.FixedColumnWidth(64), 1: const pw.FlexColumnWidth(4),
         2: const pw.FixedColumnWidth(80)};

  return pw.TableHelper.fromTextArray(
    headers: headers,
    headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9),
    headerDecoration: const pw.BoxDecoration(color: PdfColors.grey100),
    cellStyle: const pw.TextStyle(fontSize: 8),
    cellAlignment: pw.Alignment.centerLeft,
    columnWidths: widths,
    oddRowDecoration: const pw.BoxDecoration(color: PdfColors.grey50),
    data: rows.map((t) {
      final dataStr = t['data']?.toString() ?? '';
      String dataFmt = dataStr;
      try { dataFmt = DateFormat('dd/MM/yy').format(DateTime.parse(dataStr)); } catch (_) {}
      final valorFmt = fmt.format((t['valor'] as num?)?.toDouble() ?? 0);
      final env = ((t['envelopes'] as Map?)?['nome_envelope'] as String?) ?? '';
      if (mostrarEnvelope) return [dataFmt, (t['descricao'] ?? '').toString(), env, valorFmt];
      return [dataFmt, (t['descricao'] ?? '').toString(), valorFmt];
    }).toList(),
  );
}
