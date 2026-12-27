import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/cozinha_provider.dart';
import '../../core/providers/seu_dia_provider.dart';
import '../../core/services/app_navigator.dart';
import '../../core/services/avisos_viver_service.dart';
import '../../core/services/mascote_aviso.dart';
import '../../ui/theme/nb_theme.dart';
import '../../ui/unicorn/unicorn.dart';
import '../cuidar/alimentacao/navegacao.dart';
import '../cuidar/pecas/tela_simples.dart';
import '../planos/sheet_pagamento_conta.dart';
import '../sheets/comum.dart' show avisar;
import 'curtir_telas.dart';
import 'dia_telas.dart';

/// Seu dia, no topo da primeira tela: a pergunta, uma coisa por vez e o fim.
class SeuDia extends ConsumerWidget {
  const SeuDia({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final e = ref.watch(seuDiaProvider);
    if (e == null) return const SizedBox.shrink();
    final modo = e.meu.modo;
    if (modo == null) return const _Pergunta();
    final restam = e.meu.restam(e.tarefas);
    return restam.isEmpty ? _Fim(modo, e.meu) : _Agora(modo, e, restam);
  }
}

class _Pergunta extends ConsumerWidget {
  const _Pergunta();

  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('Como está o seu dia?', style: NBText.secao),
        const GuiaFala(UnicornType.happy, 'Toque no que mais parece com o seu dia. Eu mostro só o que cabe nele.',
            mais: 'Eu monto o seu dia de acordo com a sua resposta. No dia normal, mostro as coisas de sempre. No dia corrido, coisas rápidas. No dia difícil, só o que não pode esperar. Só você vê a sua resposta.'),
        for (final m in ModoDia.values) Resposta(m.nome, texto: m.texto, onTap: () => ref.escolherModo(m)),
        LinkCuidar('Não quero responder hoje', onTap: () => ref.escolherModo(ModoDia.normal)),
      ]);
}

class _Agora extends ConsumerWidget {
  const _Agora(this.modo, this.e, this.restam);
  final ModoDia modo;
  final EstadoDia e;
  final List<Tarefa> restam;

  void _feito(WidgetRef ref, Tarefa t) {
    ref.marcarTarefa('feitos', t.chave);
    avisar('Feito: ${t.titulo[0].toLowerCase()}${t.titulo.substring(1)}.', desfazer: () => ref.desmarcarTarefa('feitos', t.chave));
  }

  void _adiar(WidgetRef ref, Tarefa t) {
    ref.marcarTarefa('adiados', t.chave);
    final agora = DateTime.now(), hora = DateTime(agora.year, agora.month, agora.day, 18), lembra = t.conta != null && agora.isBefore(hora);
    if (lembra) AvisosViver.marcar(AvisosViver.conta, Mascote.geronimo, hora, t.atrasada ? 'Conta em aberto' : 'Conta que vence hoje', '${t.conta!['nome'] ?? 'Uma conta'} ainda não foi marcada como paga.', abre: 'contas', discreto: true);
    avisar(
        lembra
            ? '${t.atrasada ? 'A conta já venceu' : 'A conta vence hoje'}. Vou lembrar você às 18h, só uma vez.'
            : t.conta != null
                ? 'Amanhã esta conta aparece de novo, no começo da lista.'
                : 'Ficou para amanhã. Sem problema.', desfazer: () {
      ref.desmarcarTarefa('adiados', t.chave);
      if (lembra) AvisosViver.desmarcar(AvisosViver.conta);
    });
  }

  void _abrir(BuildContext context, WidgetRef ref, Tarefa t) {
    switch (t.abre) {
      case Abre.receita:
        ref.read(cozinhaProvider.notifier).abrir(t.receita!);
        abrirDestino(Destino.alimentacao);
        ref.irComida(TelaComida.ingredientes);
      case Abre.comida:
        abrirDestino(Destino.comer);
      case Abre.alimentacao:
        abrirDestino(Destino.alimentacao);
      case Abre.contas:
        abrirDestino(Destino.contas);
      case Abre.treino:
        abrirDestino(Destino.exercicios);
      case Abre.ideia:
        ref.outraIdeiaDoDia();
      case Abre.nada:
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = restam.first, total = e.tarefas.length, fora = total - restam.length, faltam = restam.length - 1;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('O que fazer agora', style: NBText.secao),
      GuiaFala(UnicornType.happy, falaDoDia(modo, comecou: fora > 0),
          humor: UnicornMood.focus,
          mais: 'Olhe só para o cartão grande. É a única coisa para fazer agora. Terminou? Toque em “${t.conta == null ? 'Já fiz' : 'Já paguei'}” e eu mostro a próxima. Não vai dar? Toque em “Deixar para amanhã”.'),
      PontosDePasso(fora, total),
      CartaoCuidar(filhos: [
        Row(children: [Quadro(t.icone), const SizedBox(width: 12), Expanded(child: Text(t.de, style: apoio))]),
        const SizedBox(height: 8),
        Text(t.titulo, style: NBText.tituloTela.copyWith(fontSize: 23, height: 1.2)),
        const SizedBox(height: 4),
        Text(t.texto, style: NBText.corpo),
        t.conta == null
            ? BotaoLargo('Já fiz', tipo: TipoBotao.principal, onTap: () => _feito(ref, t))
            : BotaoLargo('Já paguei', tipo: TipoBotao.principal, onTap: () => abrirPagamentoConta(context, ref, t.conta!)),
        if (t.botao.isNotEmpty) BotaoLargo(t.botao, onTap: () => _abrir(context, ref, t)),
        LinkCuidar('Deixar para amanhã', onTap: () => _adiar(ref, t)),
      ]),
      if (faltam > 0) Text(faltam == 1 ? 'Depois falta só mais uma coisa.' : 'Depois faltam mais $faltam coisas.', textAlign: TextAlign.center, style: apoio),
      if (modo == ModoDia.dificil) ...[const SizedBox(height: 12), const FalarComRabbit()],
      LinkCuidar('Por que isto agora?', onTap: () => abrirTela(context, PorqueAgora(t))),
      LinkCuidar('Ver o dia todo', onTap: () => abrirTela(context, const DiaTodo())),
      LinkCuidar('Mudar como está o meu dia', onTap: ref.mudarModo),
    ]);
  }
}

/// No dia difícil, um caminho direto para quem cuida da mente.
class FalarComRabbit extends StatelessWidget {
  const FalarComRabbit({super.key});

  @override
  Widget build(BuildContext context) => Atalho('coracao', 'Falar com o Rabbit', 'Ele ajuda quando o dia está pesado', onTap: () => abrirDestino(Destino.mente));
}

class _Fim extends ConsumerWidget {
  const _Fim(this.modo, this.meu);
  final ModoDia modo;
  final MeuDia meu;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('Por hoje é só isso', style: NBText.secao),
        GuiaFala(
            UnicornType.sweet,
            humor: UnicornMood.celebrate,
            modo == ModoDia.dificil
                ? 'Você passou pelo mais importante. Agora pode descansar.'
                : meu.adiados.isNotEmpty
                    ? 'O que ficou para amanhã, amanhã eu mostro. O resto do dia é seu.'
                    : 'O resto do dia é seu. Aproveite!'),
        CartaoCuidar(titulo: 'Nada mais para fazer', filhos: [
          Text('O aplicativo não vai inventar mais tarefas. Se quiser, veja ideias para curtir o resto do dia.', style: NBText.corpo),
          BotaoLargo('Ver ideias para curtir', tipo: TipoBotao.principal, onTap: () => abrirTela(context, const CurtirTela())),
        ]),
        LinkCuidar('Ver o dia todo', onTap: () => abrirTela(context, const DiaTodo())),
        LinkCuidar('Mudar como está o meu dia', onTap: ref.mudarModo),
      ]);
}
