import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/guia_provider.dart';
import '../../core/providers/relogio_provider.dart';
import '../../ui/components/nb_components.dart';
import '../../ui/theme/nb_theme.dart';
import '../../ui/unicorn/unicorn.dart';
import '../afazeres/afazeres_tela.dart' show abrirAfazeres;
import '../cuidar/pecas/tela_simples.dart';
import 'afazeres_guia.dart';
import 'ajustes_guia.dart';
import 'dia_inteiro.dart';
import 'montar_guia.dart';
import 'passo_agora.dart';
import 'servicos/mudou_dia.dart';
import 'servicos/servicos_tela.dart';

/// Na primeira tela: só o que fazer agora. O resto fica dentro do guia.
class CartaoGuia extends ConsumerWidget {
  const CartaoGuia({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final e = ref.watch(guiaProvider);
    if (e == null) return const SizedBox.shrink();
    if (!e.r.pronta) return Atalho('relogio', 'Montar o meu guia do dia', 'Ele diz uma coisa por vez, na hora certa', onTap: () => abrirTela(context, const GuiaTela()));
    final p = e.agora;
    return CartaoNB(
      onTap: () => abrirTela(context, const GuiaTela()),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          RostoGuia(p?.quem ?? 'sweet', tamanho: 68),
          const SizedBox(width: NBSpacing.m),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(p == null ? 'Meu guia' : p.inicio > e.minuto + 5 ? 'A próxima coisa, às ${horaDita(p.inicio)}' : 'O que fazer agora', style: apoio),
              Text(p?.titulo ?? 'O dia acabou', style: NBText.tituloTela.copyWith(fontSize: 21)),
              Text(p?.texto ?? 'O que você fez já valeu.', style: NBText.corpo),
            ]),
          ),
        ]),
        BotaoLargo('Abrir o meu guia', tipo: TipoBotao.principal, onTap: () => abrirTela(context, const GuiaTela())),
      ]),
    );
  }
}

class GuiaTela extends ConsumerWidget {
  const GuiaTela({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final e = ref.watch(guiaProvider);
    ref.watch(relogioProvider);
    if (e == null) return const TelaSimples('Meu guia', filhos: [Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()))]);
    if (!e.r.pronta) return const MontarGuia();
    final p = e.agora, d = e.depois;
    return TelaSimples('Meu guia', filhos: [
      if (p == null) ...[
        const GuiaFala(UnicornType.sweet, 'O dia acabou. O que você fez já valeu.', humor: UnicornMood.love),
        CartaoCuidar(titulo: 'Seu dia', filhos: [
          Text('${e.feitos == 0 ? 'Hoje foi dia de descansar.' : 'Você fez ${e.feitos} ${e.feitos == 1 ? 'coisa' : 'coisas'}.'} O que ficou não vira dívida: amanhã começa do zero.', style: NBText.corpo),
        ]),
      ] else ...[
        PassoAgora(e, p, key: ValueKey('${p.chave}${p.afazer}${e.dia}')),
        if (d != null) Text('Depois: ${d.titulo}, às ${horaDita(d.inicio)}', textAlign: TextAlign.center, style: forte),
        const SizedBox(height: 10),
        PontosDePasso(e.passos.indexWhere((x) => x.chave == p.chave), e.passos.length),
        const SizedBox(height: 6),
        ServicoDoDia(e),
        if (e.r.servicos) BotaoLargo('Me chamaram agora', onTap: () => abrirTela(context, const MudouDia())),
        if (e.d.leve)
          CartaoCuidar(titulo: 'Dia leve ligado', cor: NBColors.ambarClaro, filhos: [
            Text('${e.r.servicos ? 'Tudo mais curto. Comer e descansar ficam iguais.' : 'Exercício de 5 minutos e estudo de 15. O resto igual.'}${e.r.afazeresNoGuia && e.afazeres.isNotEmpty ? ' Só um afazer, o mais importante. Os outros esperam na lista.' : ''}', style: NBText.corpo),
            BotaoLargo('Voltar ao dia normal', onTap: () => ref.mudarGuia((x) => x.mudar('leve', false))),
          ])
        else
          BotaoLargo('Hoje estou com muito cansaço', onTap: () => ref.mudarGuia((x) => x.mudar('leve', true))),
      ],
      BotaoLargo('Ver o dia inteiro', onTap: () => abrirTela(context, const DiaInteiro())),
      BotaoLargo('Ver a lista de afazeres', onTap: () => abrirAfazeres(context)),
      if (e.r.servicos) Atalho('estrela', 'Trabalho, metas e família', 'Fotos com prazo, mensagens e acordar cedo', onTap: () => abrirTela(context, const ServicosTela())),
      LinkCuidar('Mudar horários, estudos e avisos', onTap: () => abrirTela(context, const AjustesGuia())),
    ]);
  }
}
