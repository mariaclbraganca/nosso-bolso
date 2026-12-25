import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/plano/origem_orcamento.dart';
import '../../../core/plano/plano_mes.dart';
import '../../../core/providers/plano_mensal_provider.dart' show mesDeHoje;
import '../../../core/providers/plano_provider.dart';
import '../../../ui/theme/nb_theme.dart';

/// Limite do mês em andamento, ou null se a tela está em outro mês.
LimiteMes? limiteDeHoje(LimiteMes? l) => l?.mes == mesDeHoje() ? l : null;

/// "De onde sai o valor?" ao incluir uma categoria no mês em andamento.
class OrigemDoValor extends ConsumerWidget {
  const OrigemDoValor({super.key, required this.valor, required this.fonte, required this.onFonte, this.exceto});
  final double valor;

  /// Categoria escolhida, sobra (id null) ou nenhuma fonte (null).
  final FonteOrcamento? fonte;
  final ValueChanged<FonteOrcamento?> onFonte;
  final String? exceto;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (valor <= 0) return const SizedBox.shrink();
    final l = limiteDeHoje(ref.watch(limiteMesProvider).valueOrNull);
    final fontes = l == null ? const <FonteOrcamento>[] : fontesDoMes(l, exceto: exceto);
    final escolhida = fontes.where((f) => fonte != null && f.id == fonte!.id).firstOrNull;
    final e = EfeitoCategoriaNova(l, valor, escolhida);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const SizedBox(height: NBSpacing.l),
      DropdownButtonFormField<FonteOrcamento?>(
        key: ValueKey('origem-${fontes.length}-${escolhida?.id}-${escolhida == null}'),
        initialValue: escolhida,
        isExpanded: true,
        decoration: const InputDecoration(labelText: 'De onde sai o valor'),
        items: [
          for (final f in fontes)
            DropdownMenuItem(value: f, child: Text('${f.nome} · tem ${brl(f.disponivel)}', overflow: TextOverflow.ellipsis)),
          const DropdownMenuItem(value: null, child: Text('Ainda não sei')),
        ],
        onChanged: onFonte,
      ),
      const SizedBox(height: NBSpacing.s),
      Text(_explicacao(e), style: NBText.legenda),
      if (e.acimaDoQueResta > 0)
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            'A estimativa passa ${brl(e.acimaDoQueResta)} do que resta no mês.',
            style: NBText.legenda.copyWith(color: NBColors.ambarTexto, fontWeight: FontWeight.w700),
          ),
        ),
    ]);
  }

  static String _explicacao(EfeitoCategoriaNova e) {
    final falta = e.semCobertura > 0 ? ' Faltam ${brl(e.semCobertura)} para cobrir a estimativa.' : '';
    final f = e.fonte;
    if (f == null) return 'O "Pode gastar" não sobe. O gasto desconta quando acontecer.';
    if (f.id == null) return '"Pode gastar" sobe de ${brl(e.podeGastarAntes)} para ${brl(e.podeGastarDepois)}, usando a sobra.$falta';
    return '${f.nome} cede ${brl(e.coberto)}. O total do mês não muda.$falta';
  }
}
