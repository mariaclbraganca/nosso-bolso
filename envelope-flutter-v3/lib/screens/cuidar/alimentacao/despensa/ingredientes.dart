import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/cuidar/alimentos.dart';
import '../../../../core/cuidar/cardapio.dart';
import '../../../../core/cuidar/cardapio_textos.dart';
import '../../../../core/cuidar/despensa/comidas.dart';
import '../../../../core/cuidar/despensa/preparo.dart';
import '../../../../core/providers/comida_provider.dart';
import '../../../../core/providers/cozinha_provider.dart';
import '../../../../ui/theme/nb_theme.dart';
import '../../pecas/icone.dart';
import '../../pecas/linhas.dart';
import '../../pecas/pecas.dart';
import '../ideia_comida.dart' show Passador;
import '../navegacao.dart';
import 'acoes_despensa.dart';
import 'guia.dart';

/// Antes de ensinar: o que pegar e quanto, para todos e para a própria pessoa.
class Ingredientes extends ConsumerWidget {
  const Ingredientes(this.m, this.r, {super.key});
  final MinhaComida m;
  final Receita r;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.watch(cozinhaProvider), cozinha = ref.read(cozinhaProvider.notifier), n = c.pessoas, mm = m.momento;
    final conselho = [for (final t in meuPrato(mm, r, semGramas: m.eu.semCalorias)) if (!t.contains('pelo treino') && t != 'A porção que deixar você bem.') t];
    String q(String k, double v) => quantoDe(k, v, r.guia!.ing[k]!.$2, semGramas: m.eu.semCalorias);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TopoDespensa(r.nome),
      GuiaRaposa(c.tudoSeparado ? 'Tudo na mesa! Agora eu ensino a fazer.' : 'Primeiro, pegue os ingredientes. Pegou? Toque no nome. Depois eu ensino a fazer.', feliz: c.tudoSeparado),
      CartaoCuidar(titulo: 'Quantas pessoas vão comer?', filhos: [
        Passador(n == 1 ? '1 pessoa: você' : '$n pessoas',
            menos: n > 1 ? () => cozinha.mudar(c.copia(pessoas: n - 1)) : null, mais: n < 8 ? () => cozinha.mudar(c.copia(pessoas: n + 1)) : null),
      ]),
      CartaoCuidar(titulo: 'Ingredientes', filhos: [
        Text(n == 1 ? 'Quantidade para você.' : 'Quantidade para $n pessoas. Embaixo, a sua parte.', style: apoio),
        for (final k in c.usados)
          _Ingrediente(
            comidas[k]!.nome,
            q(k, paraTodos(mm, r, k, n)),
            [
              if (n > 1) 'Sua parte: ${q(k, minhaParte(mm, r, k))}',
              if (extraDe(mm, r, k) > 0) 'Já com ${q(k, extraDe(mm, r, k))} a mais, pelo seu treino',
            ],
            pego: c.separados.contains(k),
            onTap: () => cozinha.separar(k),
            onNaoTenho: () {
              ref.read(semQualProvider.notifier).state = k;
              ref.irComida(TelaComida.semIngrediente);
              marcarUm(ref, m.casa, k, false);
            },
          ),
        if (c.sem.isNotEmpty) Text('Vai ficar sem: ${junta([for (final k in c.sem) nomeComida(k)])}.', style: apoio),
      ]),
      if (conselho.isNotEmpty) CartaoCuidar(titulo: 'O seu prato', cor: NBColors.lavandaClara, filhos: [Pontos(conselho)]),
      BotaoLargo(c.noMeio != null ? 'Continuar do passo ${c.passo + 1}' : 'Me ensine o primeiro passo', tipo: TipoBotao.principal, onTap: () => ref.irComida(TelaComida.cozinhar)),
      if (c.noMeio != null)
        LinkCuidar('Começar do primeiro passo', onTap: () {
          cozinha.mudar(c.copia(passo: 0));
          ref.irComida(TelaComida.cozinhar);
        }),
    ]);
  }
}

class _Ingrediente extends StatelessWidget {
  const _Ingrediente(this.nome, this.quantidade, this.notas, {required this.pego, required this.onTap, required this.onNaoTenho});
  final String nome, quantidade;
  final List<String> notas;
  final bool pego;
  final VoidCallback onTap, onNaoTenho;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: NBColors.linha))),
        child: Row(children: [
          Expanded(
            child: Semantics(
              checked: pego,
              button: true,
              child: InkWell(
                onTap: onTap,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Row(children: [
                    CaixaMarcada(pego),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(nome, style: forte),
                        Text(quantidade, style: forte.copyWith(fontSize: 18, color: NBColors.verde)),
                        for (final t in notas) Text(t, style: apoio),
                      ]),
                    ),
                  ]),
                ),
              ),
            ),
          ),
          if (!pego) TextButton(onPressed: onNaoTenho, style: TextButton.styleFrom(minimumSize: const Size(48, 48)), child: Text('Não tenho', semanticsLabel: 'Não tenho $nome')),
        ]),
      );
}

/// Quadradinho que fica verde quando está marcado.
class CaixaMarcada extends StatelessWidget {
  const CaixaMarcada(this.marcada, {super.key});
  final bool marcada;

  @override
  Widget build(BuildContext context) => Container(
        width: 32,
        height: 32,
        alignment: Alignment.center,
        decoration: BoxDecoration(
            color: marcada ? NBColors.verde : NBColors.cartao, borderRadius: BorderRadius.circular(9), border: Border.all(color: marcada ? NBColors.verde : NBColors.tintaSuave, width: 2)),
        child: marcada ? const Icone('ok', tamanho: 20, cor: Colors.white) : null,
      );
}

/// Faltou um ingrediente: segue sem ele, troca de comida ou volta.
class SemIngrediente extends ConsumerWidget {
  const SemIngrediente(this.m, {super.key});
  final MinhaComida m;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final k = ref.watch(semQualProvider), nome = nomeComida(k), da = dispensaveis.contains(k), c = ref.watch(cozinhaProvider);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TopoDespensa('Sem $nome'),
      GuiaRaposa('Sem problema. ${da ? 'Dá para fazer sem $nome. ' : ''}Já anotei $nome na lista do mercado.${da ? '' : ' Vamos trocar de comida?'}'),
      if (da)
        BotaoLargo('Fazer sem $nome', tipo: TipoBotao.principal, onTap: () {
          ref.read(cozinhaProvider.notifier).mudar(c.copia(sem: {...c.sem, k}.toList(), separados: [for (final x in c.separados) if (x != k) x]));
          ref.irComida(TelaComida.ingredientes);
        }),
      BotaoLargo('Trocar por outra comida', tipo: da ? TipoBotao.contorno : TipoBotao.principal, onTap: () {
        ref.read(cozinhaProvider.notifier).terminar();
        ref.read(trocaIdeiaProvider.notifier).state = 0;
        ref.irComida(TelaComida.comer);
      }),
      LinkCuidar('Achei! Eu tenho $nome', onTap: () {
        ref.irComida(TelaComida.ingredientes);
        marcarUm(ref, m.casa, k, true);
      }),
    ]);
  }
}
