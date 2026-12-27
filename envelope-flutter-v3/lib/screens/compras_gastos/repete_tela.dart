import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/compras_gastos_provider.dart';
import '../../core/providers/economia_provider.dart';
import '../../ui/theme/nb_theme.dart';
import '../../ui/unicorn/unicorn.dart';
import '../cuidar/pecas/tela_simples.dart';
import '../meta_gasto/meta_escolher.dart';
import '../sheets/comum.dart' show avisar;

/// Pequeno, mas muitas vezes. Mudar as vezes é só uma conta: não muda o plano.
class RepeteTela extends ConsumerWidget {
  const RepeteTela({super.key});

  /// A meta é de um gasto por mês: vai a categoria que mais diminuiu.
  void _levar(BuildContext context, WidgetRef ref, Map<String, double> menos) {
    final m = menos.entries.where((e) => e.value > 0).toList()..sort((a, b) => b.value.compareTo(a.value));
    if (m.isEmpty) return avisar('Primeiro diminua as vezes de algum gasto.');
    final hoje = DateTime.now(), g = ref.read(gastosDoMesProvider(mesDeHoje)).where((g) => g.id == m.first.key).firstOrNull;
    if (g == null || g.limite <= 0 || !contaDaMeta(g, mesDeHoje, hoje).cabe) {
      avisar('Este gasto não tem espaço para meta neste mês. Escolha outro ou espere o mês que vem.');
      abrirTela(context, const EscolherGastoTela());
      return;
    }
    if (m.length > 1) avisar('A meta é de um gasto por vez. Comecei por ${g.nome}.');
    abrirTela(context, ValorDaMetaTela(g, menos: m.first.value));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = ref.watch(seRepeteProvider), vez = ref.watch(vezesProvider), menos = <String, double>{};
    for (final g in l) {
      menos[g.categoria] = (menos[g.categoria] ?? 0) + (g.vezes - (vez[g.g.nome] ?? g.vezes)) * g.porVez;
    }
    final dif = menos.values.fold(0.0, (a, b) => a + b).roundToDouble();
    void muda(GastoLido g, int d) => ref.read(vezesProvider.notifier).state = {...vez, g.g.nome: ((vez[g.g.nome] ?? g.vezes) + d).clamp(0, 99)};
    return TelaSimples('Gastos que se repetem', filhos: [
      GuiaFala(
          UnicornType.geronimo,
          l.isEmpty
              ? 'Ainda não vi gasto que se repete. Preciso de dois meses com lançamentos.'
              : dif > 0
                  ? 'Assim vocês gastam ${brl(dif)} a menos por mês.'
                  : dif < 0
                      ? 'Assim vocês gastam ${brl(-dif)} a mais por mês.'
                      : 'Pequeno, mas muitas vezes. Mude as vezes e veja a diferença.',
          mais: 'Junto as compras do mesmo lugar e conto as vezes no mês. É a média dos últimos três meses com lançamentos.'),
      for (final g in l)
        if (vez[g.g.nome] ?? g.vezes case final int x)
          CartaoCuidar(titulo: g.nome, filhos: [
            Text('$x ${x == 1 ? 'vez' : 'vezes'} de uns ${brl(g.porVez.roundToDouble())}. Dá perto de ${brl((x * g.porVez).roundToDouble())} por mês', style: NBText.corpo),
            const SizedBox(height: 8),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              BotaoRedondo('menos', dica: '${g.nome}: uma vez a menos', cor: NBColors.verdeClaro, onTap: x == 0 ? null : () => muda(g, -1)),
              SizedBox(width: 96, child: Text('$x', textAlign: TextAlign.center, style: NBText.saldo.copyWith(fontSize: 34))),
              BotaoRedondo('mais', dica: '${g.nome}: uma vez a mais', cor: NBColors.verdeClaro, onTap: () => muda(g, 1)),
            ]),
            if (x != g.vezes) Text('Hoje são ${g.vezes} ${g.vezes == 1 ? 'vez' : 'vezes'}.', style: apoio),
          ]),
      if (l.isNotEmpty)
        CartaoCuidar(cor: NBColors.ambarClaro, titulo: 'Isto é só uma conta', filhos: [
          Text('Nada muda no “Pode gastar”. Se quiserem usar de verdade, ponham como meta do mês.', style: NBText.corpo),
          const SizedBox(height: 10),
          BotaoLargo('Levar para a meta do mês', onTap: () => _levar(context, ref, menos)),
          if (vez.isNotEmpty) LinkCuidar('Voltar ao que é hoje', onTap: () => ref.read(vezesProvider.notifier).state = const {}),
        ]),
    ]);
  }
}
