import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/mente_provider.dart';
import '../../core/services/app_navigator.dart';
import '../../ui/theme/nb_theme.dart';
import '../../ui/unicorn/unicorn.dart';
import '../cuidar/pecas/tela_simples.dart';
import '../sheets/comum.dart' show avisar;
import 'ajuda_mente.dart';
import 'boas.dart';
import 'calma.dart';
import 'combinado.dart';
import 'dias_mente.dart';
import 'preocupacao.dart';
import 'sente.dart';
import 'sono.dart';

/// Fala do Rabbit, o único que fala neste módulo.
class FalaRabbit extends StatelessWidget {
  const FalaRabbit(this.texto, {super.key, this.mais = '', this.humor = UnicornMood.wave});
  final String texto, mais;
  final UnicornMood humor;
  @override
  Widget build(BuildContext context) => GuiaFala(UnicornType.rabbit, texto, mais: mais, humor: humor);
}

/// Volta para o começo do módulo.
void voltarParaMente(BuildContext context) => Navigator.of(context).popUntil((r) => r.isFirst);

class MenteScreen extends ConsumerWidget {
  const MenteScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final m = ref.watch(menteProvider);
    return TelaSimples('Cuidando da mente', onVoltar: () => abrirDestino(Destino.modulos), filhos: [
      const FalaRabbit('Oi! Eu sou o Rabbit e cuido da mente com você. Toque no que quer fazer.',
          mais: 'Eu sou o Rabbit. A raposa cuida da comida e da saúde do corpo, e eu cuido da mente. Tudo que você faz aqui é só seu: ninguém da família vê. Eu não substituo médico nem psicólogo.'),
      for (final l in m.deHoje) _Lembrar(l),
      if (m.conversar) const _Conversa(),
      BotaoGrande('Dizer como estou agora', 'Eu mostro o que pode ajudar', icone: 'coracao', principal: true, onTap: () => abrirTela(context, const SenteTela())),
      BotaoGrande('Acalmar a mente', 'Três jeitos simples, de um a três minutos', icone: 'nuvem', onTap: () => abrirTela(context, const CalmaTela())),
      const PrecisoDeAjuda(),
      LinkCuidar('Ver tudo o que o Rabbit faz', onTap: () => abrirTela(context, const TudoDoRabbit())),
      const Nota('Só você vê o que marca aqui.', meio: true),
    ]);
  }
}

class TudoDoRabbit extends ConsumerWidget {
  const TudoDoRabbit({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => TelaSimples('Tudo o que o Rabbit faz', filhos: [
        const FalaRabbit('Escolha uma coisa. As outras ficam aqui para quando você quiser.', mais: 'Cada botão faz uma coisa diferente. Nenhum é obrigatório, e eu não cobro se você ficar dias sem abrir.'),
        BotaoGrande(Acao.tira.nome, Acao.tira.texto, icone: 'lapis', onTap: () => abrirTela(context, const TirarPreocupacao())),
        BotaoGrande(Acao.sono.nome, 'Quatro passos, um de cada vez', icone: 'lua', onTap: () => abrirTela(context, const SonoTela())),
        BotaoGrande(Acao.bom.nome, Acao.bom.texto, icone: 'ovo', onTap: () => abrirTela(context, const CoisasBoasTela())),
        BotaoGrande('Ver como foram meus dias', 'O que você marcou nesta semana', icone: 'dias', onTap: () => abrirTela(context, const DiasMenteTela())),
        BotaoGrande('Preparar meu combinado', 'O que me ajuda em um dia difícil', icone: 'lista', onTap: () => abrirTela(context, ref.read(menteProvider).temCombinado ? const MeuCombinado() : const PerguntasCombinado())),
        BotaoGrande('Ajudar uma pessoa da casa', 'O que dizer e o que evitar', icone: 'gente', onTap: () => abrirTela(context, const AjudarAlguem())),
        const PrecisoDeAjuda(),
      ]);
}

/// O que a pessoa pediu para lembrar hoje.
class _Lembrar extends ConsumerWidget {
  const _Lembrar(this.l);
  final Lembrete l;

  void _tirar(WidgetRef ref, String dito) {
    final antes = ref.read(menteProvider).lembretes;
    ref.trocarLembretes([for (final x in antes) if (x.id != l.id) x]);
    avisar(dito, desfazer: () => ref.trocarLembretes(antes));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => CartaoCuidar(titulo: l.compra ? 'Ontem você deixou uma compra para hoje' : 'Você pediu para eu lembrar', cor: NBColors.ambarClaro, filhos: [
        Text(l.compra ? 'Ainda quer comprar? As duas respostas estão certas.' : l.texto, style: NBText.corpo.copyWith(fontSize: 17)),
        BotaoLargo(l.compra ? 'Ainda quero' : 'Já resolvi', tipo: TipoBotao.principal, onTap: () => _tirar(ref, l.compra ? 'Certo. Você pensou com calma.' : 'Que bom. Tirei daqui.')),
        BotaoLargo(l.compra ? 'Não quero mais' : 'Escolher um passo pequeno', onTap: () => l.compra ? _tirar(ref, 'Certo. Tirei daqui.') : abrirTela(context, PassoPequeno(l.texto))),
      ]);
}

/// Aparece uma vez depois de muitos dias difíceis.
class _Conversa extends StatelessWidget {
  const _Conversa();
  @override
  Widget build(BuildContext context) => BotaoGrande('Posso falar uma coisa com você?', 'O Rabbit pensou em você', icone: 'coracao', onTap: () => abrirTela(context, const DiasSeguidos()));
}

class PrecisoDeAjuda extends StatelessWidget {
  const PrecisoDeAjuda({super.key});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Material(
          color: NBColors.estouroClaro,
          borderRadius: BorderRadius.circular(20),
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () => abrirTela(context, const FalarComAlguem()),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Linha('Preciso de ajuda agora', texto: 'Telefones que atendem de graça', traco: false, inicio: const Icone('fone', cor: NBColors.estouro), fim: const Icone('vai', cor: NBColors.estouro)),
            ),
          ),
        ),
      );
}
