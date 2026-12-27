import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/screens/extrato/extrato_pdf.dart';

void main() {
  final linhas = [
    {'data': '2026-12-01', 'tipo': 'receita', 'descricao': 'Exemplo de entrada', 'valor': 1000, 'envelopes': null, 'usuarios': {'nome': 'Pessoa'}},
    {'data': '2026-12-05', 'tipo': 'despesa', 'descricao': 'Exemplo de compra', 'valor': 300, 'envelopes': {'nome_envelope': 'Casa'}, 'usuarios': {'nome': 'Pessoa'}},
  ];
  test('o PDF do extrato sai com as páginas, com e sem a análise', () async {
    final sem = await montarPdfExtrato(linhas, '2026-12', DateTime(2026, 12, 27));
    final com = await montarPdfExtrato(linhas, '2026-12', DateTime(2026, 12, 27),
        analise: const AnaliseIA(status: 'atencao', titulo: 'Exemplo', insights: [InsightIA(categoria: 'Casa', tipo: 'neutro', mensagem: 'Exemplo')], projecaoMes: 'Exemplo', acoesRecomendadas: ['Exemplo']));
    expect(sem.document.pdfPageList.pages, hasLength(2));
    expect(com.document.pdfPageList.pages, hasLength(3));
    expect((await com.save()).length, greaterThan(1000));
  });
}
