import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/envelopes_provider.dart';
import '../../core/providers/transacoes_provider.dart';
import '../../core/services/app_navigator.dart';
import '../../ui/theme/nb_theme.dart';
import '../../ui/unicorn/unicorn.dart';
import '../cuidar/pecas/tela_simples.dart';
import 'curtir_telas.dart';

final _nomeDeLazer = RegExp(r'lazer|divers|passeio|entretenimento', caseSensitive: false);

/// O separado e o usado nas categorias de lazer do mês. null = não existe
/// nenhuma, e o app não inventa uma.
final lazerDoMesProvider = Provider<({double separado, double usado})?>((ref) {
  final l = [for (final e in ref.watch(envelopesViseisProvider)) if (_nomeDeLazer.hasMatch('${e['nome_envelope']}')) e];
  if (l.isEmpty) return null;
  final gastos = ref.watch(gastosPorEnvelopeNoMesProvider);
  double soma(double Function(Map<String, dynamic>) f) => l.fold(0, (s, e) => s + f(e));
  return (separado: soma((e) => (e['valor_planejado'] as num?)?.toDouble() ?? 0), usado: soma((e) => gastos[e['id']] ?? 0));
});

class DinheiroLazer extends ConsumerWidget {
  const DinheiroLazer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = ref.watch(lazerDoMesProvider), tem = l != null && l.separado > 0, resta = tem ? l.separado - l.usado : 0.0;
    return TelaSimples('Dinheiro para lazer', filhos: [
      if (tem && resta > 0)
        const GuiaFala(UnicornType.sweet, 'Este dinheiro foi separado para curtir.',
            humor: UnicornMood.love, mais: 'Ele foi separado no orçamento do mês, na categoria Lazer. Dá para usar com o que vocês quiserem até o valor que está na tela.')
      else if (tem)
        const GuiaFala(UnicornType.sweet, 'O dinheiro separado para lazer já foi usado este mês. Dá para curtir de graça.')
      else
        const GuiaFala(UnicornType.sweet, 'Este mês não há dinheiro separado para lazer, e não vou fingir que há. Dá para curtir de graça.'),
      CartaoCuidar(filhos: [
        if (tem) ...[
          Text(resta >= 0 ? 'Ainda dá para usar' : 'Passou do separado', style: NBText.corpo),
          Text(brl(resta.abs()), style: NBText.saldo.copyWith(fontSize: 36, color: resta < 0 ? NBColors.estouro : NBColors.verde)),
          Par('Separado no mês', brl(l.separado)),
          Par('Já usado', brl(l.usado)),
        ] else ...[
          Text('Neste mês não há valor separado', style: grande),
          Text('Quando sobrar, vocês podem separar um pouco em Planejar, na categoria Lazer.', style: NBText.corpo),
          BotaoLargo('Abrir Planejar', onTap: () {
            Navigator.of(context).popUntil((r) => r.isFirst);
            abrirDestino(Destino.envelopes);
          }),
        ],
        if (!tem || resta <= 0) BotaoLargo('Ver ideias de graça', tipo: TipoBotao.principal, onTap: () => abrirTela(context, const FiltroIdeia())),
      ]),
      const Nota('O valor sai do orçamento do mês, na categoria Lazer. Ele não cria dinheiro novo.'),
    ]);
  }
}
