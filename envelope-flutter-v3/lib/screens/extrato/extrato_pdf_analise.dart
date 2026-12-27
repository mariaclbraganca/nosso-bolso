part of 'extrato_pdf.dart';

pw.Page _paginaAnalise(AnaliseIA a, String mesLabel, DateTime agora) {
  final statusColor = a.status == 'alerta' ? const PdfColor.fromInt(0xFFC62828)
      : a.status == 'atencao'              ? const PdfColor.fromInt(0xFFE65100)
      :                                      const PdfColor.fromInt(0xFF2E7D32);
  final statusLabel = a.status == 'alerta' ? 'ALERTA'
      : a.status == 'atencao'              ? 'ATENCAO'
      :                                      'SAUDAVEL';

  return pw.Page(
    pageFormat: PdfPageFormat.a4,
    margin: const pw.EdgeInsets.all(40),
    build: (ctx) => pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
      pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.center, children: [
        pw.Expanded(child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
          pw.Text('Análise inteligente', style: pw.TextStyle(
            fontSize: 18, fontWeight: pw.FontWeight.bold,
          )),
          pw.Text('Gerada por Gemini AI com base nas transacoes de $mesLabel',
              style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600)),
        ])),
        pw.Container(
          padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: pw.BoxDecoration(
            color: statusColor,
            borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
          ),
          child: pw.Text(statusLabel, style: pw.TextStyle(
            fontSize: 11, fontWeight: pw.FontWeight.bold, color: PdfColors.white,
          )),
        ),
      ]),
      pw.SizedBox(height: 6),
      pw.Text(a.titulo, style: pw.TextStyle(
        fontSize: 13, fontWeight: pw.FontWeight.bold, color: statusColor,
      )),
      pw.SizedBox(height: 16),
      pw.Divider(),
      pw.SizedBox(height: 12),
      if (a.insights.isNotEmpty) ...[
        pw.Text('Pontos de atenção', style: pw.TextStyle(
          fontSize: 10, fontWeight: pw.FontWeight.bold, color: PdfColors.grey800,
        )),
        pw.SizedBox(height: 8),
        ...a.insights.map((ins) {
          final cor = ins.tipo == 'positivo' ? const PdfColor.fromInt(0xFF2E7D32)
              : ins.tipo == 'negativo'       ? const PdfColor.fromInt(0xFFC62828)
              :                                const PdfColor.fromInt(0xFF1565C0);
          final bullet = ins.tipo == 'positivo' ? 'OK'
              : ins.tipo == 'negativo'           ? '!'
              :                                    'i';
          return pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 8),
            child: pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
              pw.Container(
                width: 20, height: 20,
                decoration: pw.BoxDecoration(color: cor,
                    borderRadius: const pw.BorderRadius.all(pw.Radius.circular(10))),
                alignment: pw.Alignment.center,
                child: pw.Text(bullet, style: pw.TextStyle(
                  fontSize: 7, fontWeight: pw.FontWeight.bold, color: PdfColors.white,
                )),
              ),
              pw.SizedBox(width: 8),
              pw.Expanded(child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
                pw.Text(ins.categoria, style: pw.TextStyle(
                  fontSize: 9, fontWeight: pw.FontWeight.bold,
                )),
                pw.Text(ins.mensagem, style: const pw.TextStyle(
                  fontSize: 9, color: PdfColors.grey700,
                )),
              ])),
            ]),
          );
        }),
        pw.SizedBox(height: 16),
      ],
      if (a.projecaoMes != null) ...[
        pw.Container(
          width: double.infinity,
          padding: const pw.EdgeInsets.all(12),
          decoration: pw.BoxDecoration(
            color: PdfColors.grey100,
            borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
            border: pw.Border.all(color: PdfColors.grey300),
          ),
          child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
            pw.Text('Projeção para o fim do mês', style: pw.TextStyle(
              fontSize: 9, fontWeight: pw.FontWeight.bold,
            )),
            pw.SizedBox(height: 4),
            pw.Text(a.projecaoMes!, style: const pw.TextStyle(fontSize: 9)),
          ]),
        ),
        pw.SizedBox(height: 12),
      ],
      if (a.acoesRecomendadas.isNotEmpty) ...[
        pw.Text('Recomendações para o próximo mês', style: pw.TextStyle(
          fontSize: 10, fontWeight: pw.FontWeight.bold,
        )),
        pw.SizedBox(height: 8),
        ...a.acoesRecomendadas.asMap().entries.map((e) =>
          pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 6),
            child: pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
              pw.Text('${e.key + 1}.  ', style: pw.TextStyle(
                fontSize: 9, fontWeight: pw.FontWeight.bold,
                color: const PdfColor.fromInt(0xFF4CAF50),
              )),
              pw.Expanded(child: pw.Text(e.value,
                  style: const pw.TextStyle(fontSize: 9))),
            ]),
          ),
        ),
      ],
      pw.Spacer(),
      pw.Divider(color: PdfColors.grey200),
      pw.Text(
        'Analise gerada automaticamente em ${DateFormat("dd/MM/yyyy HH:mm").format(agora)} - Nosso Bolso',
        style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey500),
      ),
    ]),
  );
}
