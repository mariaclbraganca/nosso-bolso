part of 'extrato_pdf.dart';

pw.Page _paginaCapa(_DadosPdf d) {
  final rows = d.rows, fmt = d.fmt, mesLabel = d.mesLabel, agora = d.agora, totalReceita = d.totalReceita, totalDespesa = d.totalDespesa, saldo = d.saldo, pctDespesa = d.pctDespesa, top5env = d.top5env;
  return pw.Page(
    pageFormat: PdfPageFormat.a4,
    margin: const pw.EdgeInsets.all(0),
    build: (ctx) => pw.Column(children: [
      pw.Container(
        width: double.infinity,
        padding: const pw.EdgeInsets.fromLTRB(40, 40, 40, 32),
        decoration: const pw.BoxDecoration(color: PdfColor.fromInt(0xFF1B2A0F)),
        child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
          pw.Text('NOSSO BOLSO', style: pw.TextStyle(
            fontSize: 10, fontWeight: pw.FontWeight.bold,
            color: const PdfColor.fromInt(0xFF9ED465), letterSpacing: 2,
          )),
          pw.SizedBox(height: 8),
          pw.Text('Relatório financeiro', style: pw.TextStyle(
            fontSize: 26, fontWeight: pw.FontWeight.bold, color: PdfColors.white,
          )),
          pw.Text(mesLabel, style: const pw.TextStyle(
            fontSize: 16, color: PdfColor.fromInt(0xFFBBD99A),
          )),
          pw.SizedBox(height: 16),
          pw.Text(
            'Gerado em ${DateFormat("dd/MM/yyyy 'as' HH:mm").format(agora)}',
            style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey400),
          ),
        ]),
      ),
      pw.Expanded(child: pw.Padding(
        padding: const pw.EdgeInsets.all(40),
        child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
          pw.Row(children: [
            _kpi('Receita Total', fmt.format(totalReceita), const PdfColor.fromInt(0xFF2E7D32), icon: '+'),
            pw.SizedBox(width: 12),
            _kpi('Despesas', fmt.format(totalDespesa), const PdfColor.fromInt(0xFFC62828), icon: '-'),
            pw.SizedBox(width: 12),
            _kpi('Saldo do Mes', fmt.format(saldo),
                saldo >= 0 ? const PdfColor.fromInt(0xFF1565C0) : const PdfColor.fromInt(0xFFC62828),
                icon: saldo >= 0 ? '=' : '!'),
          ]),
          pw.SizedBox(height: 20),
          pw.Text('Comprometimento da receita', style: pw.TextStyle(
            fontSize: 9, fontWeight: pw.FontWeight.bold, color: PdfColors.grey700,
          )),
          pw.SizedBox(height: 6),
          pw.Stack(children: [
            pw.Container(height: 14, decoration: const pw.BoxDecoration(
              color: PdfColors.grey200,
              borderRadius: pw.BorderRadius.all(pw.Radius.circular(7)),
            )),
            pw.Container(
              height: 14,
              width: (PdfPageFormat.a4.width - 80) * (pctDespesa / 100).clamp(0.0, 1.0),
              decoration: pw.BoxDecoration(
                color: pctDespesa > 90 ? const PdfColor.fromInt(0xFFC62828)
                     : pctDespesa > 70 ? const PdfColor.fromInt(0xFFE65100)
                     : const PdfColor.fromInt(0xFF2E7D32),
                borderRadius: const pw.BorderRadius.all(pw.Radius.circular(7)),
              ),
            ),
          ]),
          pw.SizedBox(height: 4),
          pw.Text('${pctDespesa.toStringAsFixed(1)}% da receita comprometida com despesas',
              style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600)),
          pw.SizedBox(height: 24),
          pw.Text('Despesas por categoria', style: pw.TextStyle(
            fontSize: 11, fontWeight: pw.FontWeight.bold,
          )),
          pw.SizedBox(height: 10),
          if (top5env.isNotEmpty) ...[
            ...top5env.map((e) {
              final pct = totalDespesa > 0 ? e.value / totalDespesa : 0.0;
              final barW = (PdfPageFormat.a4.width - 80 - 120) * pct;
              return pw.Padding(
                padding: const pw.EdgeInsets.only(bottom: 8),
                child: pw.Row(children: [
                  pw.SizedBox(width: 120, child: pw.Text(e.key,
                      style: const pw.TextStyle(fontSize: 9), maxLines: 1)),
                  pw.Expanded(child: pw.Stack(children: [
                    pw.Container(height: 10, decoration: const pw.BoxDecoration(
                      color: PdfColors.grey100,
                      borderRadius: pw.BorderRadius.all(pw.Radius.circular(5)),
                    )),
                    pw.Container(height: 10, width: barW.clamp(2, double.infinity),
                      decoration: const pw.BoxDecoration(
                        color: PdfColor.fromInt(0xFF4CAF50),
                        borderRadius: pw.BorderRadius.all(pw.Radius.circular(5)),
                      ),
                    ),
                  ])),
                  pw.SizedBox(width: 8),
                  pw.SizedBox(width: 80, child: pw.Text(fmt.format(e.value),
                      style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
                      textAlign: pw.TextAlign.right)),
                  pw.SizedBox(width: 36, child: pw.Text(
                      '${(pct * 100).toStringAsFixed(0)}%',
                      style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600),
                      textAlign: pw.TextAlign.right)),
                ]),
              );
            }),
          ],
          pw.Spacer(),
          pw.Divider(color: PdfColors.grey200),
          pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
            pw.Text('${rows.length} transacoes registradas',
                style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey500)),
            pw.Text('Nosso Bolso - Relatorio de $mesLabel',
                style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey500)),
          ]),
        ]),
      )),
    ]),
  );
}

pw.Widget _kpi(String label, String valor, PdfColor cor, {String icon = ''}) =>
    pw.Expanded(
      child: pw.Container(
        padding: const pw.EdgeInsets.all(12),
        decoration: pw.BoxDecoration(
          border: pw.Border.all(color: cor.shade(0.3)),
          borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
          color: cor.shade(0.05),
        ),
        child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
          pw.Text(label, style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700)),
          pw.SizedBox(height: 6),
          pw.Text(valor, style: pw.TextStyle(
            fontSize: 11, fontWeight: pw.FontWeight.bold, color: cor,
          )),
        ]),
      ),
    );
