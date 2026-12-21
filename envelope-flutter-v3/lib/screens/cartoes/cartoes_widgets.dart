import 'package:flutter/material.dart';
import '../../core/plano/cartoes.dart';
import '../../ui/components/nb_components.dart';
import '../../ui/theme/nb_theme.dart';

String _ddmm(String iso) => '${iso.substring(8, 10)}/${iso.substring(5, 7)}';

/// "‹ Fatura aberta ›": anda entre as faturas.
class SeletorFatura extends StatelessWidget {
  const SeletorFatura({super.key, required this.rotulo, required this.onAnterior, this.onProxima});
  final String rotulo;
  final VoidCallback onAnterior;
  final VoidCallback? onProxima;

  @override
  Widget build(BuildContext context) => Row(children: [
        IconButton(tooltip: 'Fatura anterior', onPressed: onAnterior, icon: const Icon(Icons.chevron_left_rounded)),
        Expanded(child: Text(rotulo, textAlign: TextAlign.center, style: NBText.rotulo)),
        IconButton(tooltip: 'Próxima fatura', onPressed: onProxima, icon: const Icon(Icons.chevron_right_rounded)),
      ]);
}

/// Uma linha por cartão (vencimento, ciclo e total) e, com mais de um, o total junto.
class ResumoFaturas extends StatelessWidget {
  const ResumoFaturas({super.key, required this.faturas});
  final List<({Cartao cartao, String mes, double total})> faturas;

  @override
  Widget build(BuildContext context) {
    final soma = faturas.fold(0.0, (s, f) => s + f.total);
    return Container(
      padding: const EdgeInsets.all(NBSpacing.l),
      decoration: BoxDecoration(color: NBColors.reservaClaro, borderRadius: BorderRadius.circular(NBRadius.cartao)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (final f in faturas) ...[
          Row(children: [
            const Icon(Icons.credit_card_rounded, color: NBColors.reserva, size: 20),
            const SizedBox(width: NBSpacing.s),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${f.cartao.nome} · vence ${_ddmm(f.cartao.vencimento(f.mes))}',
                    style: NBText.rotulo.copyWith(color: NBColors.reserva)),
                Text('Compras de ${_ddmm(f.cartao.ciclo(f.mes).ini)} a ${_ddmm(_vespera(f.cartao.ciclo(f.mes).fim))}',
                    style: NBText.legenda.copyWith(color: NBColors.reserva)),
              ]),
            ),
            Text(brl(f.total), style: NBText.valorCartao.copyWith(fontSize: 18, color: NBColors.tinta)),
          ]),
          const SizedBox(height: NBSpacing.s),
        ],
        if (faturas.length > 1) ...[
          const Divider(height: 12),
          Row(children: [
            Expanded(child: Text('Total dos cartões', style: NBText.rotulo)),
            Text(brl(soma), style: NBText.valorCartao.copyWith(fontSize: 20)),
          ]),
        ],
      ]),
    );
  }
}

String _vespera(String iso) {
  final d = DateTime.parse(iso).subtract(const Duration(days: 1));
  return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

/// Compras do ciclo, com quem comprou (e o cartão, quando mostra todos).
class ListaComprasCartao extends StatelessWidget {
  const ListaComprasCartao({super.key, required this.compras, required this.nomeDe, required this.nomeCartao});
  final List<CompraCartao> compras;
  final Map<String, String> nomeDe;
  final Map<String, String> nomeCartao;

  @override
  Widget build(BuildContext context) {
    if (compras.isEmpty) {
      return CartaoNB(child: Text('Nenhuma compra nesta fatura.', style: NBText.legenda));
    }
    final total = compras.fold(0.0, (s, c) => s + c.valor);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(child: Text('Compras (${compras.length})', style: NBText.secao)),
        Text(brl(total), style: NBText.rotulo),
      ]),
      const SizedBox(height: NBSpacing.s),
      CartaoNB(
        child: Column(children: [
          for (final c in compras)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(children: [
                SizedBox(width: 44, child: Text(_ddmm(c.data), style: NBText.legenda)),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(c.descricao, maxLines: 1, overflow: TextOverflow.ellipsis, style: NBText.corpo.copyWith(fontSize: 14)),
                    Text(
                      [
                        if (nomeDe[c.usuarioId] != null) nomeDe[c.usuarioId]!,
                        if (nomeCartao[c.cartaoId] != null) nomeCartao[c.cartaoId]!,
                        if (c.pendente) 'sem categoria',
                      ].join(' · '),
                      style: NBText.legenda.copyWith(color: c.pendente ? NBColors.ambarTexto : NBColors.tintaSuave),
                    ),
                  ]),
                ),
                Text(brl(c.valor), style: NBText.rotulo),
              ]),
            ),
        ]),
      ),
    ]);
  }
}
