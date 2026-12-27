import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/cuidar/alimentos.dart';
import '../../../../core/cuidar/cardapio.dart';
import '../../../../core/cuidar/cardapio_textos.dart';
import '../../../../core/providers/ajuda_provider.dart';
import '../../../../core/providers/comida_provider.dart';
import '../../../../core/providers/cozinha_provider.dart';
import '../../../../ui/theme/nb_theme.dart';
import '../../pecas/linhas.dart';
import '../../pecas/pecas.dart';
import '../navegacao.dart';
import 'figura_comida.dart';
import 'guia.dart';

/// Abre a sugestão do começo: o tipo vem da hora do dia.
void verOQueComer(WidgetRef ref) {
  ref.read(tipoComidaProvider.notifier).state = null;
  ref.read(trocaIdeiaProvider.notifier).state = 0;
  ref.irComida(TelaComida.comer);
}

/// Mostra os ingredientes primeiro; o passo a passo vem depois.
void aprenderReceita(WidgetRef ref, Receita r) {
  ref.read(cozinhaProvider.notifier).abrir(r.nome);
  ref.irComida(TelaComida.ingredientes);
}

/// Uma comida por vez, escolhida para quem está com o celular.
class Comer extends ConsumerWidget {
  const Comer(this.m, {super.key});
  final MinhaComida m;

  String _fala(String? tipo) {
    final q = refeicaoDaHora(m.agora.hour);
    return switch (tipo) {
      'semfogo' => 'Tudo bem não cozinhar hoje. Esta não precisa de fogão.',
      'sempre' => 'Esta é uma das suas comidas de sempre.',
      'rapido' => 'Esta fica pronta rapidinho.',
      'leve' => 'Escolhi uma comida leve.',
      'lanche' => 'Para o lanche, escolhi esta comida para você.',
      'refeicao' => 'Escolhi este prato completo para você.',
      _ => 'Para o ${q.toLowerCase()}, escolhi esta comida para você.',
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pedido = ref.watch(tipoComidaProvider), tipo = pedido ?? tipoDaHora(m.agora.hour);
    final l = escolher(m.momento, tipo, sempre: m.deSempre), r = l.isEmpty ? null : l[ref.watch(trocaIdeiaProvider) % l.length];
    if (r == null) {
      final vazia = m.casa.lista.isEmpty;
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const TopoDespensa('O que comer agora'),
        GuiaRaposa(vazia
            ? 'Ainda não sei o que tem na sua casa. Me mostre o cupom do mercado ou marque os alimentos.'
            : tipo == 'sempre' && m.deSempre.isEmpty
                ? 'Você ainda não guardou nenhuma comida de sempre. Quando terminar uma receita, eu pergunto se quer guardar.'
                : 'Não achei comida desse tipo com o que tem em casa. Vamos tentar outro tipo?'),
        if (vazia) ...[
          BotaoLargo('Guardar as compras', tipo: TipoBotao.principal, onTap: () => ref.irComida(TelaComida.compras)),
          BotaoLargo('Marcar o que tem em casa', onTap: () => ref.irComida(TelaComida.casaTem)),
        ] else ...[
          BotaoLargo('Escolher outro tipo de comida', tipo: TipoBotao.principal, onTap: () => ref.irComida(TelaComida.tipoComida)),
          BotaoLargo('Guardar as compras', onTap: () => ref.irComida(TelaComida.compras)),
        ],
      ]);
    }
    final falta = m.momento.falta(r);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const TopoDespensa('O que comer agora'),
      GuiaRaposa(_fala(pedido), feliz: true),
      CartaoCuidar(filhos: [
        if (m.ajuda('figura')) FiguraComida(r.guia!.figura),
        Text(r.nome, style: grande.copyWith(fontSize: 21)),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 6, children: [Etiqueta('${r.minutos} minutos'), if (falta.isNotEmpty) Etiqueta('Falta comprar: ${nomeComida(falta.first)}')]),
        const SizedBox(height: 12),
        Text('Por que esta comida?', style: forte),
        Pontos(motivos(m.momento, r)),
      ]),
      BotaoLargo('Quero esta. Me ensine a fazer', tipo: TipoBotao.principal, onTap: () => aprenderReceita(ref, r)),
      if (l.length > 1) BotaoLargo('Mostrar outra comida', onTap: () => ref.read(trocaIdeiaProvider.notifier).state++),
      LinkCuidar('Quero outro tipo de comida', onTap: () => ref.irComida(TelaComida.tipoComida)),
      if (m.momento.freio.isNotEmpty) Text('Para as porções, siga a orientação do seu médico.', textAlign: TextAlign.center, style: NBText.legenda.copyWith(fontSize: 14.5)),
    ]);
  }
}

class EscolherTipo extends ConsumerWidget {
  const EscolherTipo(this.m, {super.key});
  final MinhaComida m;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const TopoDespensa('Tipo de comida'),
        const GuiaRaposa('Como você quer comer agora? Toque em um.'),
        for (final MapEntry(key: k, value: (nome, texto)) in tiposComida.entries)
          BotaoGrande(nome, k == 'sempre' && m.deSempre.isEmpty ? 'Você ainda não guardou nenhuma' : texto, onTap: () {
            ref.read(tipoComidaProvider.notifier).state = k;
            ref.read(trocaIdeiaProvider.notifier).state = 0;
            ref.irComida(TelaComida.comer);
          }),
      ]);
}
