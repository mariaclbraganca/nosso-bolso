import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/afazeres_provider.dart';
import '../../ui/theme/nb_theme.dart';
import '../cuidar/pecas/tela_simples.dart';
import 'afazeres_tela.dart';
import 'anotar_tela.dart';
import 'convites_afazeres.dart';
import 'cores.dart';
import 'de_antes_tela.dart';
import 'pecas_afazeres.dart';

/// Na primeira tela: quem chamou você e o que há para hoje.
class AfazeresInicio extends ConsumerWidget {
  const AfazeresInicio({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = ref.watch(afazeresProvider).valueOrNull, hoje = ref.watch(hojeProvider);
    if (a == null || a.eu.isEmpty) return const SizedBox.shrink();
    final antes = a.deAntes(hoje).length, l = [...a.doDia(hoje), ...a.feitosEm(hoje)];
    return ComMinhaCor(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const ConvitesAfazeres(),
        CartaoCuidar(titulo: 'Afazeres de hoje', filhos: [
          if (antes > 0) Resposta(antes == 1 ? 'Ficou uma coisa de antes' : 'Ficaram $antes coisas de antes', texto: 'Toque para decidir, uma por vez', onTap: () => abrirColorida(context, const DeAntesTela())),
          if (l.isEmpty) Text('Nada anotado para hoje.', style: NBText.corpo),
          for (final x in l) ItemAfazer(x, key: ValueKey(x.chave)),
          BotaoLargo('Anotar', tipo: TipoBotao.principal, onTap: () => abrirColorida(context, const AnotarAfazeres())),
          BotaoLargo('Abrir a lista e o calendário', onTap: () => abrirAfazeres(context)),
        ]),
      ]),
    );
  }
}
