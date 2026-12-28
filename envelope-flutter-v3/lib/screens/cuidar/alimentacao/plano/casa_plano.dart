import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/cuidar/alimentos.dart' show junta;
import '../../../../core/cuidar/cardapio.dart';
import '../../../../core/cuidar/plano_alimentar/em_casa.dart';
import '../../../../core/cuidar/plano_alimentar/montar.dart';
import '../../../../core/cuidar/plano_alimentar/trocas.dart';
import '../../../../core/providers/plano_alimentar_provider.dart';
import '../../../../ui/theme/nb_theme.dart';
import '../../pecas/linhas.dart';
import '../../pecas/pecas.dart';
import '../despensa/acoes_despensa.dart';
import '../ideia_comida.dart';
import '../navegacao.dart';

String _nomes(List<String> l) => junta([for (final k in l) trocas[k]!.nome.split(' (').first.toLowerCase()]);

/// O que falta em casa para seguir o plano, com um toque para a lista.
class FaltaNoPlano extends ConsumerWidget {
  const FaltaNoPlano(this.m, {super.key});
  final MeuPlano m;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final casa = m.m.casa;
    if (m.rascunho || casa.lista.isEmpty) return const SizedBox.shrink();
    final acabou = semCerteza(m.dia, casa.situacao, EmCasa.acabou), duvida = semCerteza(m.dia, casa.situacao, EmCasa.naoSei);
    final naLista = [...acabou, for (final k in duvida) if (casa.levar(chaveDaCompra(k))) k], sem = [for (final k in duvida) if (!naLista.contains(k)) k];
    if (naLista.isEmpty && sem.isEmpty) {
      return CartaoCuidar(titulo: 'Tem tudo em casa', filhos: [Text('Dá para seguir o plano com o que está na despensa.', style: NBText.corpo)]);
    }
    return CartaoCuidar(titulo: 'O que falta em casa', filhos: [
      if (naLista.isNotEmpty) Text('Já na lista do mercado: ${_nomes(naLista)}.', style: NBText.corpo),
      if (sem.isNotEmpty) ...[
        if (naLista.isNotEmpty) const SizedBox(height: 8),
        Text('Não sei se tem: ${_nomes(sem)}.', style: NBText.corpo),
        BotaoLargo(sem.length == 1 ? 'Pôr na lista do mercado' : 'Pôr os ${sem.length} na lista do mercado',
            tipo: TipoBotao.principal, onTap: () => marcarAlimentos(ref, pedidoDeCompra(sem), 'Na lista do mercado: ${_nomes(sem)}.')),
      ],
      if (naLista.isNotEmpty) LinkCuidar('Ver a lista do mercado', onTap: () => ref.irComida(TelaComida.mercado)),
      Text('A lista é da casa toda. Ninguém vê que veio do seu plano.', style: apoio),
    ]);
  }
}

/// Receitas que usam só o que está nesta refeição.
class ReceitasDoPlano extends ConsumerWidget {
  const ReceitasDoPlano(this.m, this.refeicao, this.linhas, {super.key});
  final MeuPlano m;
  final String refeicao;
  final List<LinhaPlano> linhas;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = m.rascunho ? const <Receita>[] : receitasDaRefeicao(m.p, m.m.momento, m.m.todas, refeicao, linhas, tem: m.tem);
    if (l.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(l.length == 1 ? 'Receita que combina' : 'Receitas que combinam', style: forte),
        for (final r in l)
          Linha(r.nome,
              texto: '${r.casa == null ? '' : 'Da família. '}${r.minutos} minutos${m.m.momento.comidas?.isNotEmpty == true && m.m.momento.temTudo(r) ? '. Tem tudo em casa' : ''}',
              fim: const Icon(Icons.chevron_right_rounded, color: NBColors.verde), onTap: () {
            ref.read(veioDoPlanoProvider.notifier).state = true;
            verReceita(ref, r);
          }),
        Text('Use as quantidades do seu plano.', style: apoio),
      ]),
    );
  }
}
