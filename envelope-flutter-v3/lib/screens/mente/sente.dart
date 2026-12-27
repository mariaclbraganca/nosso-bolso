import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/mente_provider.dart';
import '../../core/providers/seu_dia_provider.dart';
import '../../core/services/app_navigator.dart';
import '../../ui/theme/nb_theme.dart';
import '../../ui/unicorn/unicorn.dart';
import '../cuidar/pecas/tela_simples.dart';
import '../sheets/comum.dart' show avisar;
import 'ajuda_mente.dart';
import 'boas.dart';
import 'calma.dart';
import 'mente_screen.dart';
import 'preocupacao.dart';
import 'sono.dart';

class SenteTela extends ConsumerWidget {
  const SenteTela({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => TelaSimples('Como você está agora?', filhos: [
        const FalaRabbit('Toque no que mais parece com você agora. Só você vê.', mais: 'Não é um teste e não existe resposta certa. É só para eu saber como ajudar agora. Ninguém da família vê o que você marcou.'),
        for (final s in Sente.values)
          Resposta(s.nome, onTap: () {
            ref.dizerComoEstou(s);
            abrirTela(context, IdeiasDoRabbit(s));
          }),
        LinkCuidar('Não quero responder', onTap: () => Navigator.pop(context)),
        const PrecisoDeAjuda(),
      ]);
}

/// Abre o que a pessoa escolheu fazer.
void fazer(BuildContext context, WidgetRef ref, Acao a) {
  switch (a) {
    case Acao.ar:
      abrirTela(context, const RespirarTela());
    case Acao.volta:
      abrirTela(context, const EmVoltaTela());
    case Acao.tira:
      abrirTela(context, const TirarPreocupacao());
    case Acao.sono:
      abrirTela(context, const SonoTela());
    case Acao.bom:
      abrirTela(context, const CoisasBoasTela());
    case Acao.conversa:
      abrirTela(context, const FalarComAlguem());
    case Acao.leve:
      deixarDiaLeve(context, ref);
    case Acao.esperar:
      ref.guardarPreocupacao('', amanha: true, compra: true);
      avisar('Combinado. Amanhã, às 10h, eu pergunto se você ainda quer comprar.');
  }
}

void deixarDiaLeve(BuildContext context, WidgetRef ref) {
  ref.escolherModo(ModoDia.dificil);
  voltarParaMente(context);
  abrirDestino(Destino.modulos);
  avisar('Pronto. Hoje ficou só o que não pode esperar.');
}

class IdeiasDoRabbit extends ConsumerWidget {
  const IdeiasDoRabbit(this.s, {super.key});
  final Sente s;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final m = ref.watch(menteProvider), ajuda = m.doCombinado('ajuda'), bem = s == Sente.bem;
    // O que já ajudou a pessoa vem primeiro.
    final acoes = [...s.acoes.where((a) => m.ajudou.contains(a.name)), ...s.acoes.where((a) => !m.ajudou.contains(a.name))];
    return TelaSimples(s.nome, filhos: [
      FalaRabbit(s.fala, humor: bem ? UnicornMood.celebrate : UnicornMood.thinking, mais: 'São só ideias. Você pode fazer uma, ou nenhuma. Se quiser falar com uma pessoa, toque em “Preciso de ajuda agora”.'),
      if (s == Sente.acelerado) CartaoCuidar(cor: NBColors.ambarClaro, filhos: [Text(avisoAcelerado, style: NBText.corpo)]),
      if (ajuda.isNotEmpty && !bem) CartaoCuidar(titulo: 'O que você disse que ajuda', cor: CorCuidar.aguaClara, filhos: [Text('${emFrase(ajuda)}.', style: NBText.corpo)]),
      for (final a in acoes) Resposta(a.nome, texto: m.ajudou.contains(a.name) ? 'Já ajudou você antes' : a.texto, onTap: () => fazer(context, ref, a)),
      LinkCuidar(bem ? 'Fechar' : 'Não quero fazer nada agora', onTap: () => voltarParaMente(context)),
      if (!bem) const PrecisoDeAjuda(),
    ]);
  }
}
