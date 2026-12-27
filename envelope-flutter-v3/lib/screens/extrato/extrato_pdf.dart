import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../../core/constants.dart';
import '../../core/providers/usuarios_provider.dart';
import '../../core/providers/mes_provider.dart';
import '../../core/services/gemini_key_service.dart';
import '../../core/utils/extrato_calculos.dart';

part 'extrato_pdf_ia.dart';
part 'extrato_pdf_capa.dart';
part 'extrato_pdf_analise.dart';
part 'extrato_pdf_tabelas.dart';

// ─── Funções públicas de exportação ───────────────────────────────────────────

Future<List<Map<String, dynamic>>> buscarTransacoesExtrato(
  WidgetRef ref,
  String mes,
) async {
  final familiaId = ref.read(perfilUsuarioLogadoProvider).valueOrNull?['familia_id'];
  if (familiaId == null) throw 'Família não encontrada.';

  final dataInicio = '$mes-01';
  final parts = mes.split('-');
  final ano = int.parse(parts[0]);
  final mNum = int.parse(parts[1]);
  final ultimoDia = DateTime(ano, mNum + 1, 0).day;
  final dataFim = '$mes-${ultimoDia.toString().padLeft(2, '0')}';

  final rows = await supabase
      .from('transacoes')
      .select('data, tipo, descricao, valor, envelopes(nome_envelope), usuarios(nome)')
      .eq('familia_id', familiaId)
      .gte('data', dataInicio)
      .lte('data', dataFim)
      .isFilter('deleted_at', null)
      .order('data', ascending: true);

  return List<Map<String, dynamic>>.from(rows as List);
}

/// O que as páginas do PDF mostram.
typedef _DadosPdf = ({
  List<Map<String, dynamic>> rows, NumberFormat fmt, String mesLabel, DateTime agora,
  double totalReceita, double totalDespesa, double totalAbast, double saldo, double pctDespesa, List<MapEntry<String, double>> top5env,
});

/// Monta as páginas: capa, análise (quando a IA respondeu) e tabelas.
Future<pw.Document> montarPdfExtrato(List<Map<String, dynamic>> rows, String mes, DateTime agora, {AnaliseIA? analise}) async {
  final totais = ExtratoCalculos.calcular(rows), mesLabel = mesLabelLongo(mes);
  final _DadosPdf d = (
    rows: rows, fmt: NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$'), mesLabel: mesLabel, agora: agora,
    totalReceita: totais.totalReceita, totalDespesa: totais.totalDespesa, totalAbast: totais.totalAbast, saldo: totais.saldo,
    pctDespesa: ExtratoCalculos.pctComprometido(totais.totalReceita, totais.totalDespesa), top5env: ExtratoCalculos.topEnvelopes(totais.porEnvelope),
  );
  final doc = pw.Document()..addPage(_paginaCapa(d));
  if (analise != null) doc.addPage(_paginaAnalise(analise, mesLabel, agora));
  return doc..addPage(_paginasTabelas(d));
}

Future<void> exportarPdf(
  BuildContext context,
  WidgetRef ref,
  String mes,
) async {
  final messenger = ScaffoldMessenger.of(context);
  _snack(context, 'Buscando transacoes...');
  try {
    final rows = await buscarTransacoesExtrato(ref, mes);
    final fmt  = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');
    final agora = DateTime.now();
    final mesLabel = mesLabelLongo(mes);

    final totais       = ExtratoCalculos.calcular(rows);
    final totalReceita = totais.totalReceita;
    final totalDespesa = totais.totalDespesa;
    final totalAbast   = totais.totalAbast;
    final porEnvelope  = totais.porEnvelope;
    final saldo        = totais.saldo;

    if (context.mounted) _snack(context, 'Analisando com IA...');
    AnaliseIA? analise;
    try {
      analise = await _analisarComGemini(
        mes: mes, mesLabel: mesLabel, rows: rows,
        totalReceita: totalReceita, totalDespesa: totalDespesa,
        totalAbast: totalAbast, saldo: saldo,
        porEnvelope: porEnvelope, fmt: fmt,
      );
    } catch (e) {
      debugPrint('PDF IA falhou: $e');
    }

    if (context.mounted) _snack(context, 'Montando PDF...');
    final doc = await montarPdfExtrato(rows, mes, agora, analise: analise);

    await Printing.sharePdf(
      bytes: await doc.save(),
      filename: 'extrato_$mes.pdf',
    );
  } catch (e) {
    messenger.showSnackBar(SnackBar(
      content: Text('Erro ao gerar PDF: $e'),
      backgroundColor: Colors.red,
      duration: const Duration(seconds: 3),
    ));
  }
}

// ─── Helpers internos ──────────────────────────────────────────────────────────

void _snack(BuildContext context, String msg) {
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
    content: Text(msg),
    duration: const Duration(seconds: 2),
  ));
}
