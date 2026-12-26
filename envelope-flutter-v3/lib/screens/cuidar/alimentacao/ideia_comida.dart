import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/cuidar/alimentos.dart';
import '../../../core/cuidar/cardapio.dart';
import '../../../core/cuidar/cardapio_textos.dart';
import '../../../core/providers/comida_provider.dart';
import '../../../ui/theme/nb_theme.dart';
import '../pecas/folha.dart';
import '../pecas/linhas.dart';
import '../pecas/pecas.dart';
import 'navegacao.dart';

/// Abre o prato já preenchido com a receita, para a pessoa conferir.
void comiReceita(WidgetRef ref, MinhaComida m, Receita r) {
  ref.read(pratoProvider.notifier).state =
      Prato(qual: m.momento.proxima ?? refeicaoDaHora(m.agora.hour), itens: r.itens, nome: r.nome, receita: r.casa?.chave);
  ref.irComida(TelaComida.prato);
}

void verReceita(BuildContext context, WidgetRef ref, MinhaComida m, Receita r) {
  if (r.casa != null) {
    ref.read(receitaAbertaProvider.notifier).state = r.casa!.chave;
    return ref.irComida(TelaComida.receita);
  }
  var pessoas = (m.casa.moradores.length + 1).clamp(1, 8);
  abrirFolha(context, r.nome, (c, mudar) => [
        Text('Cerca de ${r.minutos} minutos', style: apoio),
        const SizedBox(height: 8),
        Passador('$pessoas ${pessoas == 1 ? 'pessoa' : 'pessoas'}',
            menos: pessoas > 1 ? () => mudar(() => pessoas--) : null, mais: pessoas < 8 ? () => mudar(() => pessoas++) : null),
        for (final e in r.itens.entries) Linha(alimentos[e.key]!.nome, fim: Text(medida(e.key, e.value * pessoas), style: NBText.corpo)),
        const SizedBox(height: 8),
        Pontos(r.passos, numerados: true),
        if (!m.emJejum)
          BotaoLargo('Já comi', tipo: TipoBotao.principal, onTap: () {
            Navigator.pop(c);
            comiReceita(ref, m, r);
          }),
        BotaoLargo('Fechar', onTap: () => Navigator.pop(c)),
      ]);
}

class Passador extends StatelessWidget {
  const Passador(this.texto, {super.key, required this.menos, required this.mais});
  final String texto;
  final VoidCallback? menos, mais;

  @override
  Widget build(BuildContext context) => Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        BotaoRedondo('menos', dica: 'Menos', cor: NBColors.verdeClaro, frente: NBColors.verdeProfundo, onTap: menos),
        Flexible(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Text(texto, textAlign: TextAlign.center, style: forte))),
        BotaoRedondo('mais', dica: 'Mais', cor: NBColors.verdeClaro, frente: NBColors.verdeProfundo, onTap: mais),
      ]);
}

class MeuPrato extends StatelessWidget {
  const MeuPrato(this.m, this.r, {super.key});
  final MinhaComida m;
  final Receita r;

  @override
  Widget build(BuildContext context) => Destaque('O seu prato', cor: NBColors.lavandaClara, filho: Pontos(meuPrato(m.momento, r)));
}

/// A ideia da próxima refeição, com o porquê.
class IdeiaComida extends ConsumerWidget {
  const IdeiaComida(this.m, {super.key});
  final MinhaComida m;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final q = m.momento.proxima, l = m.ideias, r = l.isEmpty ? null : l[ref.watch(trocaIdeiaProvider) % l.length];
    final titulo = m.emJejum ? 'Para quando o jejum terminar' : q == null ? 'Se bater fome' : 'Ideia para o ${q.toLowerCase()}';
    final vazia = m.casa.itens.isEmpty && m.casa.faltando.isEmpty;
    return CartaoCuidar(titulo: titulo, filhos: [
      if (r == null) ...[
        Text(
            vazia
                ? 'Ainda não sei o que tem em casa. Marque na Despensa ou leia um cupom do mercado, e eu passo a sugerir.'
                : 'Com o que está marcado na despensa, não achei uma ideia para você. O que acabou já está na lista do mercado.',
            style: NBText.corpo),
        BotaoLargo(vazia ? 'Contar o que tem' : 'Ver a despensa', tipo: vazia ? TipoBotao.principal : TipoBotao.contorno, onTap: () => ref.irComida(TelaComida.despensa)),
        LinkCuidar('Nossas receitas', onTap: () => ref.irComida(TelaComida.receitas)),
      ] else ...[
        Text(r.nome, style: grande),
        Text('Cerca de ${r.minutos} minutos', style: apoio),
        Destaque('Por que isso?', filho: Pontos(porque(m.momento, r))),
        MeuPrato(m, r),
        BotaoLargo('Ver como faz', tipo: TipoBotao.principal, onTap: () => verReceita(context, ref, m, r)),
        BotaoLargo('Uma panela, o prato de cada um', onTap: () => ref.irComida(TelaComida.familia)),
        Wrap(alignment: WrapAlignment.center, children: [
          if (l.length > 1) TextButton(onPressed: () => ref.read(trocaIdeiaProvider.notifier).state++, child: const Text('Outra ideia')),
          TextButton(onPressed: () => ref.irComida(TelaComida.receitas), child: const Text('Nossas receitas')),
          if (!m.emJejum) TextButton(onPressed: () => comiReceita(ref, m, r), child: const Text('Já comi isso')),
        ]),
      ],
    ]);
  }
}

/// Uma panela só: aqui aparece o prato de quem está olhando.
class PratoDaFamilia extends ConsumerWidget {
  const PratoDaFamilia(this.m, {super.key});
  final MinhaComida m;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = m.ideias;
    if (l.isEmpty) return const TopoComida('Uma panela, o prato de cada um');
    final r = l[ref.watch(trocaIdeiaProvider) % l.length];
    final atencao = [
      for (final p in m.casa.restricoes)
        if (contem(r.itens, [for (final e in (p['evita'] as List?) ?? const []) '$e']) case final c when c.isNotEmpty)
          '${p['nome']} não come ${junta([for (final e in c) restricoes[e]!.toLowerCase()])}.',
    ];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const TopoComida('Uma panela, o prato de cada um'),
      const FalaCuidar.raposa('Ninguém precisa cozinhar três vezes. Eu só mudo o prato.'),
      const SizedBox(height: 12),
      CartaoCuidar(titulo: r.nome, filhos: [
        Text('Cerca de ${r.minutos} minutos, para todos', style: apoio),
        BotaoLargo('Ver como faz', onTap: () => verReceita(context, ref, m, r)),
      ]),
      CartaoCuidar(titulo: 'O seu prato', filhos: [Pontos(meuPrato(m.momento, r))]),
      if (atencao.isNotEmpty) CartaoCuidar(titulo: 'Atenção na mesa', cor: NBColors.ambarClaro, filhos: [Pontos(atencao)]),
      Text('Cada pessoa da casa vê o próprio prato no celular dela. O motivo não aparece para os outros.', textAlign: TextAlign.center, style: apoio),
    ]);
  }
}
