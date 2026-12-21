import 'package:flutter/material.dart';
import '../../../core/plano/sugestao_orcamento.dart';
import '../../../core/services/sugestao_orcamento_ia.dart';
import '../../../ui/theme/nb_theme.dart';

/// Sugestão do Astrix para o orçamento: valor e motivo por categoria, com
/// "Aplicar" em cada linha. Aplicar só preenche o campo; nada é salvo até o
/// botão "Salvar orçamento".
class SugestaoOrcamentoCard extends StatefulWidget {
  const SugestaoOrcamentoCard({
    super.key,
    required this.resumos,
    required this.nomeMes,
    required this.disponivel,
    required this.atual,
    required this.onAplicar,
  });
  final List<ResumoCategoria> resumos;
  final String nomeMes;
  final double disponivel;
  final double Function(String id) atual;
  final void Function(String id, double valor) onAplicar;

  @override
  State<SugestaoOrcamentoCard> createState() => _SugestaoOrcamentoCardState();
}

class _SugestaoOrcamentoCardState extends State<SugestaoOrcamentoCard> {
  SugestaoOrcamento? _s;
  bool _carregando = false;

  Future<void> _pedir() async {
    setState(() => _carregando = true);
    final r = await SugestaoOrcamentoIa.pedir(
        resumos: widget.resumos, nomeMes: widget.nomeMes, disponivelParaCategorias: widget.disponivel);
    if (mounted) setState(() => (_s = r, _carregando = false));
  }

  @override
  Widget build(BuildContext context) {
    final s = _s;
    final nomes = {for (final r in widget.resumos) r.id: r.nome};
    final aviso = s == null ? null : avisoDoTotal(s.itens, widget.disponivel);
    final pendentes = s?.itens.where((i) => (widget.atual(i.id) - i.valor).abs() >= 0.01).toList() ?? const [];
    return Container(
      padding: const EdgeInsets.all(NBSpacing.l),
      decoration: BoxDecoration(
        color: NBColors.cartao,
        borderRadius: BorderRadius.circular(NBRadius.cartao),
        border: Border.all(color: NBColors.linha),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.auto_awesome_rounded, color: NBColors.verdeProfundo, size: 20),
          const SizedBox(width: NBSpacing.s),
          Expanded(child: Text('SUGESTÃO DO ASTRIX PARA ${widget.nomeMes.toUpperCase()}', style: NBText.eyebrow)),
        ]),
        const SizedBox(height: 6),
        Text(
          s == null
              ? 'O Astrix lê o que a família gastou nos últimos 3 meses e sugere quanto pôr em cada categoria.'
              : s.porIa
                  ? (s.comentario ?? 'Sugestão feita pela IA a partir dos seus gastos reais.')
                  : 'A IA não respondeu agora: sugestão pela média dos últimos 3 meses.',
          style: NBText.legenda,
        ),
        const SizedBox(height: NBSpacing.m),
        if (s == null)
          OutlinedButton.icon(
            onPressed: _carregando ? null : _pedir,
            icon: _carregando
                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.auto_awesome_outlined, size: 18),
            label: Text(_carregando ? 'Analisando os gastos…' : 'Pedir sugestão'),
          )
        else ...[
          for (final i in s.itens) _linha(i, nomes[i.id] ?? 'Categoria'),
          if (aviso != null) ...[
            const SizedBox(height: NBSpacing.s),
            Text(aviso, style: NBText.legenda.copyWith(color: NBColors.estouro, fontWeight: FontWeight.w700)),
          ],
          const SizedBox(height: NBSpacing.s),
          Row(children: [
            TextButton(onPressed: _carregando ? null : _pedir, child: const Text('Pedir de novo')),
            const Spacer(),
            FilledButton(
              onPressed: pendentes.isEmpty ? null : () {
                for (final i in pendentes) {
                  widget.onAplicar(i.id, i.valor);
                }
                setState(() {});
              },
              child: Text(pendentes.isEmpty ? 'Tudo aplicado' : 'Aplicar tudo'),
            ),
          ]),
        ],
      ]),
    );
  }

  Widget _linha(SugestaoCategoria i, String nome) {
    final atual = widget.atual(i.id);
    final igual = (atual - i.valor).abs() < 0.01;
    return Padding(
      padding: const EdgeInsets.only(bottom: NBSpacing.m),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(nome, style: NBText.rotulo),
            Text('${brl(atual)} → ${brl(i.valor)}', style: NBText.corpo.copyWith(fontSize: 14)),
            Text(i.motivo, style: NBText.legenda),
          ]),
        ),
        igual
            ? const Padding(padding: EdgeInsets.all(8), child: Icon(Icons.check_rounded, color: NBColors.verde))
            : TextButton(
                onPressed: () => setState(() => widget.onAplicar(i.id, i.valor)),
                child: const Text('Aplicar'),
              ),
      ]),
    );
  }
}
