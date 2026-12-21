import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/plano/analise_orcamento.dart';
import '../../../core/plano/plano_mes.dart';
import '../../../core/utils/moeda.dart';
import '../../../ui/components/nb_components.dart';
import '../../../ui/theme/nb_theme.dart';

/// "Fecha e sobra R$ X" / "Não fecha: faltam R$ X", os envelopes em risco e as
/// sugestões (as de envelope têm Aplicar e Desfazer; o orçado só muda ao salvar).
class AnaliseOrcamentoCard extends StatelessWidget {
  const AnaliseOrcamentoCard({
    super.key,
    required this.analise,
    required this.aplicadas,
    required this.onAplicar,
    required this.onDesfazer,
  });
  final AnaliseOrcamento analise;
  final Set<String> aplicadas;
  final ValueChanged<Sugestao> onAplicar;
  final ValueChanged<Sugestao> onDesfazer;

  @override
  Widget build(BuildContext context) {
    final a = analise;
    final cor = a.fecha ? NBColors.verde : NBColors.estouro;
    final titulo = a.fecha
        ? (a.sobra > 300 ? 'Fecha e sobra ${brl(a.sobra)}' : 'Fecha, mas no limite (${brl(a.sobra)})')
        : 'Não fecha: faltam ${brl(-a.sobra)}';
    final texto = a.fecha
        ? (a.riscos.isEmpty
            ? 'As categorias cobrem o que vocês costumam gastar. Veja o que fazer com a sobra.'
            : 'Fecha, mas ${a.riscos.length} categoria(s) estão abaixo do que vocês costumam gastar.')
        : (a.riscos.isEmpty
            ? 'O orçado passa do que entra no mês. Veja onde ajustar.'
            : 'Além de não fechar, ${a.riscos.length} categoria(s) podem estourar (${brl(a.estouroPrevisto)}).');
    return CartaoNB(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(a.fecha ? Icons.check_circle_rounded : Icons.warning_amber_rounded, color: cor, size: 20),
          const SizedBox(width: NBSpacing.s),
          Expanded(child: Text(titulo, style: NBText.rotulo.copyWith(color: cor))),
        ]),
        const SizedBox(height: 4),
        Text(texto, style: NBText.legenda),
        if (a.riscos.isNotEmpty) ...[
          const SizedBox(height: NBSpacing.m),
          Text('CATEGORIAS QUE PODEM ESTOURAR', style: NBText.eyebrow),
          for (final r in a.riscos)
            LinhaPrevia(
              rotulo: '${r.env.nome} · previsto ${brl(r.env.orcado)}, média ${brl(r.env.media)}',
              valor: -r.falta,
            ),
        ],
        if (a.sugestoes.isNotEmpty) ...[
          const SizedBox(height: NBSpacing.m),
          Text(a.fecha ? 'O QUE FAZER COM A SOBRA' : 'SUGESTÕES PARA FECHAR', style: NBText.eyebrow),
          for (final s in a.sugestoes) _LinhaSugestao(s: s, aplicada: aplicadas.contains(s.chave), onAplicar: onAplicar, onDesfazer: onDesfazer),
        ],
      ]),
    );
  }
}

class _LinhaSugestao extends StatelessWidget {
  const _LinhaSugestao({required this.s, required this.aplicada, required this.onAplicar, required this.onDesfazer});
  final Sugestao s;
  final bool aplicada;
  final ValueChanged<Sugestao> onAplicar;
  final ValueChanged<Sugestao> onDesfazer;

  @override
  Widget build(BuildContext context) {
    final cor = s.efeito >= 0 ? NBColors.verde : NBColors.ambarTexto;
    return Padding(
      padding: const EdgeInsets.only(top: NBSpacing.s),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(s.titulo, style: NBText.corpo.copyWith(fontSize: 14, fontWeight: FontWeight.w600)),
            Text(s.texto, style: NBText.legenda),
            if (s.alvo != null)
              aplicada
                  ? TextButton(onPressed: () => onDesfazer(s), child: const Text('Aplicado · desfazer'))
                  : TextButton(onPressed: () => onAplicar(s), child: Text('${s.efeito >= 0 ? 'Ajustar' : 'Subir'} para ${brl(s.alvo!)}')),
          ]),
        ),
        Text('${s.efeito >= 0 ? '+' : '−'}${brl(s.efeito.abs())}', style: NBText.rotulo.copyWith(color: cor)),
      ]),
    );
  }
}

/// Monta a análise com o orçado digitado na tela; aplicar uma sugestão troca o
/// valor do campo (e guarda o de antes em [antes] para desfazer).
class PainelAnaliseOrcamento extends StatelessWidget {
  const PainelAnaliseOrcamento({
    super.key,
    required this.limite,
    required this.total,
    required this.envelopes,
    required this.reservas,
    required this.medias,
    required this.ctrls,
    required this.antes,
    required this.onMudou,
  });
  final LimiteMes limite;
  final double total;
  final List<Map<String, dynamic>> envelopes;
  final List<Map<String, dynamic>> reservas;
  final Map<String, double> medias;
  final Map<String, TextEditingController> ctrls;
  final Map<String, double> antes;
  final VoidCallback onMudou;

  static final _fmt = NumberFormat.currency(locale: 'pt_BR', symbol: '', decimalDigits: 2);

  @override
  Widget build(BuildContext context) {
    final analise = analisarOrcamento(
      sobra: limite.salario + limite.eventuaisNoCiclo - limite.comprometido - total,
      envelopes: [
        for (final e in envelopes)
          (
            id: e['id'] as String,
            nome: e['nome_envelope'] as String? ?? '',
            orcado: parseMoeda(ctrls[e['id']]?.text ?? ''),
            media: medias[e['id']] ?? 0,
          ),
      ],
      reservasMensais: [
        for (final r in reservas) (nome: r['nome_envelope'] as String? ?? '', valor: (r['valor_planejado'] as num?)?.toDouble() ?? 0),
      ],
      antes: antes,
    );
    return AnaliseOrcamentoCard(
      analise: analise,
      aplicadas: antes.keys.toSet(),
      onAplicar: (s) {
        final c = ctrls[s.envelopeId];
        if (c == null || s.alvo == null) return;
        antes[s.chave] = parseMoeda(c.text);
        c.text = _fmt.format(s.alvo).trim();
        onMudou();
      },
      onDesfazer: (s) {
        final v = antes.remove(s.chave);
        final c = ctrls[s.envelopeId];
        if (v != null && c != null) c.text = v > 0 ? _fmt.format(v).trim() : '';
        onMudou();
      },
    );
  }
}
