import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/afazeres_provider.dart';
import '../../ui/theme/nb_theme.dart';
import '../cuidar/pecas/tela_simples.dart';
import 'acoes.dart';

/// Quem chamou e para quê. Vários da mesma pessoa viram uma pergunta só.
class ConvitesAfazeres extends ConsumerStatefulWidget {
  const ConvitesAfazeres({super.key});

  @override
  ConsumerState<ConvitesAfazeres> createState() => _ConvitesAfazeresState();
}

class _ConvitesAfazeresState extends ConsumerState<ConvitesAfazeres> {
  final _umPorUm = <String>{};

  @override
  Widget build(BuildContext context) {
    final a = ref.watch(afazeresProvider).valueOrNull, hoje = ref.watch(hojeProvider);
    if (a == null) return const SizedBox.shrink();
    final c = a.convites(hoje);
    String oQue(Afazer x) => '${x.texto}, ${minuscula(nomeDoDia(x.dia, hoje))}';
    Widget um(Afazer x) {
      final outros = [for (final i in x.quem) if (i != a.eu && i != x.de) a.nome(i)];
      return CartaoCuidar(key: ValueKey('convite-${x.chave}'), titulo: '${a.nome(x.de)} chamou você', cor: NBColors.ambarClaro, filhos: [
        Text('${oQue(x)}.${outros.isEmpty ? '' : ' Com ${juntar(outros)} também.'}', style: NBText.corpo),
        BotaoLargo('Conte comigo', tipo: TipoBotao.principal, onTap: () => ref.responderConvite(x, true)),
        BotaoLargo('Desta vez não posso', onTap: () => ref.responderConvite(x, false)),
      ]);
    }

    Widget varios(String de, List<Afazer> l) => CartaoCuidar(titulo: '${a.nome(de)} chamou você para ${l.length} coisas', cor: NBColors.ambarClaro, filhos: [
          for (final x in l) Padding(padding: const EdgeInsets.only(bottom: 4), child: Text('• ${oQue(x)}', style: NBText.corpo)),
          BotaoLargo('Conte comigo em tudo', tipo: TipoBotao.principal, onTap: () => ref.aceitarTodos(l)),
          BotaoLargo('Escolher uma por uma', onTap: () => setState(() => _umPorUm.add(de))),
        ]);

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      for (final de in {for (final x in c) x.de})
        if ([for (final x in c) if (x.de == de) x] case final l) ...l.length > 1 && !_umPorUm.contains(de) ? [varios(de, l)] : l.map(um),
    ]);
  }
}
