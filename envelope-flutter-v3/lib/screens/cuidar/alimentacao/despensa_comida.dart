import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/comida_provider.dart';
import '../../../core/providers/cozinha_provider.dart';
import '../../../core/providers/cupom_provider.dart';
import '../../../ui/theme/nb_theme.dart';
import '../pecas/pecas.dart';
import '../pecas/linhas.dart';
import 'despensa/comer.dart';
import 'despensa/guia.dart';
import 'navegacao.dart';

/// O começo da Despensa: o que ficou pela metade e três botões grandes.
class DespensaComida extends ConsumerWidget {
  const DespensaComida(this.m, {super.key});
  final MinhaComida m;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = ref.watch(cozinhaProvider).noMeio, passo = ref.watch(cozinhaProvider).passo, cupom = ref.watch(cupomProvider).estado, n = m.caderno.length;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const TopoDespensa('Despensa'),
      GuiaRaposa(ref.watch(recadoDespensaProvider) ?? 'Oi! O que você quer fazer agora? Toque em um botão.', feliz: true),
      if (r != null) _Pendente('Você estava cozinhando', '${r.nome}. Parou no passo ${passo + 1}.', 'Continuar a receita', () => ref.irComida(TelaComida.cozinhar)),
      switch (cupom) {
        EstadoCupom.lendo => _Pendente('Estou lendo o seu cupom', 'Pode usar o aplicativo. Eu mostro aqui quando terminar.', 'Ver a leitura', () => ref.irComida(TelaComida.cupomLendo)),
        EstadoCupom.pronto => _Pendente('Seu cupom está lido', 'Falta só você conferir.', 'Conferir agora', () => ref.irComida(TelaComida.cupomConferir)),
        EstadoCupom.caiu => _Pendente('O cupom ainda não foi lido', 'A foto está guardada.', 'Tentar de novo', () {
            ref.irComida(TelaComida.cupomLendo);
            ref.read(cupomProvider.notifier).deNovo();
          }),
        _ => const SizedBox.shrink(),
      },
      BotaoGrande('Ver o que comer agora', 'Eu escolho uma comida para você', icone: 'prato', principal: true, onTap: () => verOQueComer(ref)),
      BotaoGrande('Guardar as compras', 'Anotar o que chegou do mercado', icone: 'cesta', onTap: () => ref.irComida(TelaComida.compras)),
      BotaoGrande('Ver o que tem em casa', 'E a lista do que falta comprar', icone: 'casa', onTap: () => ref.irComida(TelaComida.casaTem)),
      LinkCuidar(n == 0 ? 'Nossas receitas' : 'Nossas receitas ($n)', onTap: () => ref.irComida(TelaComida.receitas)),
      LinkCuidar('Escolher como eu ajudo você', onTap: () => ref.irComida(TelaComida.comoAjudo)),
    ]);
  }
}

class _Pendente extends StatelessWidget {
  const _Pendente(this.titulo, this.texto, this.botao, this.onTap);
  final String titulo, texto, botao;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => CartaoCuidar(titulo: titulo, cor: NBColors.ambarClaro, filhos: [
        Text(texto, style: apoio),
        BotaoLargo(botao, tipo: TipoBotao.principal, onTap: onTap),
      ]);
}
