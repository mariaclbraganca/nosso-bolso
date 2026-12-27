import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/reuniao_provider.dart';
import '../../ui/components/nb_components.dart';
import '../../ui/theme/nb_theme.dart';
import '../../ui/unicorn/unicorn.dart';
import '../cuidar/pecas/tela_simples.dart';
import 'horario_reuniao.dart';
import 'passos.dart';
import 'relatorio_inteiro.dart';
import 'reuniao_tela.dart';

/// "domingo, dia 3, às 18h", contando a troca da semana.
String quandoEhAReuniao(DateTime agora, Reuniao r) {
  final d = proximasReunioes(agora, r.hora, r.mudou, quantas: 2).first;
  return '${diaFalado(d, agora).toLowerCase()}, às ${d.hour}h';
}

/// Na primeira tela: sempre no mesmo lugar, com o dia ou "está pronto".
class CartaoReuniao extends ConsumerWidget {
  const CartaoReuniao({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final agora = ref.watch(relogioReuniaoProvider), r = ref.watch(reuniaoProvider).valueOrNull ?? const Reuniao({}), pronto = relatorioPronto(agora, r.mudou);
    return CartaoNB(
      onTap: () => abrirTela(context, const InicioReuniao()),
      cor: pronto ? NBColors.verdeClaro : NBColors.cartao,
      borda: pronto ? NBColors.verde : NBColors.linha,
      child: Row(children: [
        const Quadro('gente'),
        const SizedBox(width: NBSpacing.m),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Reunião da família', style: NBText.rotulo.copyWith(fontSize: 17)),
            Text(pronto ? 'O relatório de hoje está pronto' : 'Será ${quandoEhAReuniao(agora, r)}', style: apoio),
          ]),
        ),
        const Icone('vai', cor: NBColors.verde),
      ]),
    );
  }
}

class InicioReuniao extends ConsumerWidget {
  const InicioReuniao({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final agora = ref.watch(relogioReuniaoProvider), r = ref.watch(reuniaoProvider).valueOrNull ?? const Reuniao({}), pronto = relatorioPronto(agora, r.mudou), passo = ref.watch(conversaProvider).passo;
    final parou = passo > 0 && passo < Passo.values.length;
    void comecar(int p) {
      ref.read(conversaProvider.notifier).update((c) => (passo: p, evitar: c.evitar, lazer: c.lazer));
      abrirTela(context, const ReuniaoTela());
    }

    return TelaSimples('Reunião da família', filhos: [
      const GuiaFala(UnicornType.happy, 'Todo domingo eu preparo este relatório. Ele fica pronto antes da reunião.',
          mais: 'O relatório junta o dinheiro, a comida, o corpo, as metas e os sonhos da casa. Vocês conversam um assunto por vez. No fim, escolhem até três combinados. Ninguém vê a saúde nem o humor de outra pessoa.'),
      CartaoCuidar(titulo: pronto ? 'O relatório está pronto' : 'A próxima é ${quandoEhAReuniao(agora, r)}', cor: pronto ? NBColors.verdeClaro : NBColors.cartao, filhos: [
        Text(pronto ? '${Passo.values.length} passos, cerca de 20 minutos. Um assunto por vez.' : 'Quer adiantar? O relatório mostra os últimos sete dias, até hoje.', style: NBText.corpo),
        if (parou) BotaoLargo('Continuar de onde paramos', tipo: TipoBotao.principal, onTap: () => comecar(passo)),
        BotaoLargo(parou ? 'Começar de novo' : 'Começar a reunião', tipo: parou ? TipoBotao.contorno : TipoBotao.principal, onTap: () => comecar(0)),
        BotaoLargo('Ver o relatório inteiro', onTap: () => abrirTela(context, const RelatorioInteiro())),
      ]),
      Atalho('sino', 'Horário e som', 'Todo domingo, às ${r.hora}h', onTap: () => abrirTela(context, const HorarioReuniao())),
      if (r.semanas.isNotEmpty) Atalho('dia', 'Domingos anteriores', 'Ver se a casa está melhorando', onTap: () => abrirTela(context, const DomingosAnteriores())),
    ]);
  }
}

class DomingosAnteriores extends ConsumerWidget {
  const DomingosAnteriores({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = (ref.watch(reuniaoProvider).valueOrNull ?? const Reuniao({})).semanas;
    final caiu = l.length > 1 && l.first.industrializadas < l[1].industrializadas;
    return TelaSimples('Domingos anteriores', filhos: [
      GuiaFala(UnicornType.happy, caiu ? 'A comida industrializada diminuiu desde o domingo anterior.' : 'Cada domingo guardado mostra o caminho da casa.', humor: caiu ? UnicornMood.celebrate : UnicornMood.wave),
      for (final s in l)
        CartaoCuidar(titulo: 'Dia ${s.dia.day}/${s.dia.month.toString().padLeft(2, '0')}', filhos: [
          Par('Gastos que variam na semana', reais(s.gasto)),
          Par('Comidas industrializadas', '${s.industrializadas}'),
          Par('Vezes que a casa se mexeu', '${s.movimentos}'),
        ]),
    ]);
  }
}
