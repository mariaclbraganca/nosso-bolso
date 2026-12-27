import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/compras_gastos_provider.dart';
import '../../core/providers/plano_mensal_provider.dart';
import '../../ui/components/nb_components.dart' show abrirSheet;
import '../../ui/theme/nb_theme.dart';
import '../../ui/unicorn/unicorn.dart';
import '../cuidar/pecas/tela_simples.dart';
import '../planejar/sheets/sheet_incluir_categoria.dart';
import '../sheets/comum.dart' show avisar;

/// Pneu, presente, conserto: não é todo mês, mas todo ano aparece alguma coisa.
class EventualTela extends ConsumerWidget {
  const EventualTela({super.key});

  void _separar(BuildContext context, WidgetRef ref, double valor) {
    final p = ref.read(planoMensalProvider(ref.read(mesPlanoProvider))).valueOrNull;
    if (p == null) return avisar('O plano ainda está abrindo. Tente de novo em instantes.');
    abrirSheet(context, SheetIncluirCategoria(plano: p, nome: 'Gastos de vez em quando', valor: valor));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(deVezEmQuandoProvider), nao = ref.watch(naoContarProvider);
    ref.watch(planoMensalProvider(ref.watch(mesPlanoProvider)));
    final soma = [for (final g in d.fora) if (!nao.contains(g.g.nome)) g.g.total].fold(0.0, (a, b) => a + b), porMes = (soma / d.meses).roundToDouble();
    final tempo = d.meses == 1 ? 'No mês com lançamentos' : 'Nos ${d.meses} meses com lançamentos', cobertos = d.noPlano.fold(0.0, (a, g) => a + g.g.total);
    void muda(String k) => ref.read(naoContarProvider.notifier).state = nao.contains(k) ? ({...nao}..remove(k)) : {...nao, k};
    return TelaSimples('Aparece de vez em quando', filhos: [
      GuiaFala(
          UnicornType.geronimo,
          soma > 0
              ? '$tempo, somou ${brl(soma.roundToDouble())}. É como se fossem ${brl(porMes)} por mês.'
              : d.noPlano.isNotEmpty
                  ? 'Os gastos soltos de vocês já cabem em categorias do plano. Nada para separar.'
                  : 'Ainda não vi gasto grande fora do costume.',
          mais: 'Aqui entram os gastos de 100 reais ou mais que não se repetem e não têm categoria com limite. Se um deles não vai voltar, toque em “Não contar”.'),
      if (d.fora.isNotEmpty) ...[
        CartaoCuidar(filhos: [
          for (final (i, g) in d.fora.indexed)
            Linha(g.nome, texto: '${brl(g.g.total.roundToDouble())}${nao.contains(g.g.nome) ? ', fora da conta' : ''}', traco: i > 0, fim: TextButton(onPressed: () => muda(g.g.nome), child: Text(nao.contains(g.g.nome) ? 'Contar' : 'Não contar'))),
        ]),
        Text('Não é todo mês, mas todo ano aparece alguma coisa. Guardar um pouco evita o susto.', style: NBText.corpo),
        const SizedBox(height: 12),
        if (porMes > 0) BotaoLargo('Separar ${brl(porMes)} por mês', tipo: TipoBotao.principal, onTap: () => _separar(context, ref, porMes)),
        const Nota('Separar abre o Planejar com este valor, para você conferir. O valor sai do que já existe: não cria dinheiro.'),
      ],
      if (d.noPlano.isNotEmpty) Nota(d.noPlano.length == 1 ? 'Mais 1 gasto assim, de ${brl(cobertos.roundToDouble())}, já entra no limite da categoria dele.' : 'Mais ${d.noPlano.length} gastos assim, que somam ${brl(cobertos.roundToDouble())}, já entram no limite da categoria deles.'),
    ]);
  }
}
