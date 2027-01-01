import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/plano/plano_mensal.dart';
import '../../core/plano/receita_recebida.dart';
import '../../core/providers/transacoes_provider.dart';
import '../../core/services/api_service.dart';
import '../../ui/theme/nb_theme.dart';
import '../sheets/comum.dart';
import 'plano_acoes.dart';
import 'plano_acoes_itens.dart';

/// "Não caiu": tira do plano e, se a pessoa quiser, o lançamento do Extrato.
/// Só oferece tirar o que esta receita lançou (mesmo nome e valor).
Future<void> naoCaiu(BuildContext context, PlanoAcoes acoes, Map<String, dynamic> r) async {
  final nome = r['nome'] as String? ?? 'Receita', valor = valorDaReceita(r);
  final todas = acoes.c.read(transacoesStreamProvider).valueOrNull ?? const <Map<String, dynamic>>[];
  final l = lancamentoDaReceita(todas, nome, valor, r['mes'] as String? ?? acoes.mes);
  if (l == null) {
    if (await acoes.editarReceita(r, {'recebido': false})) avisar('$nome só conta quando cair. Não mexi no Extrato: se o valor estiver lá, tire por lá.');
    return;
  }
  final tirar = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text('$nome não caiu?', style: NBText.secao),
      content: Text('O Extrato tem ${brl(valor)} em ${DateFormat('dd/MM').format(DateTime.parse(l['data'].toString()))}. Tirar de lá também?', style: NBText.corpo),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Só do plano')),
        TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Tirar dos dois')),
      ],
    ),
  );
  if (tirar == null || !await acoes.editarReceita(r, {'recebido': false})) return;
  if (!tirar) return avisar('$nome só conta quando cair. O valor continua no Extrato.');
  if (await acoes.tentar(() => ApiService.delete('/transacoes/${l['id']}', familiaId: acoes.familia))) {
    acoes.c.invalidate(transacoesStreamProvider);
    avisar('$nome saiu do plano e do saldo. O lançamento está na Lixeira do Extrato.');
  }
}
