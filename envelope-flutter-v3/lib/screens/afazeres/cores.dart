import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/afazeres_provider.dart';
import '../../core/providers/ajudas_provider.dart';
import '../../core/providers/cuidar_provider.dart';
import '../../ui/theme/nb_theme.dart';
import '../cuidar/pecas/tela_simples.dart';
import 'pecas_afazeres.dart';

/// As cores de Afazeres. Cada pessoa escolhe a sua, e vale em todo aparelho dela.
const coresAfazeres = <String, (String, Cores)>{
  'verde': ('Verde do app', Cores.app),
  'rosa': ('Rosa', Cores(Color(0xFFB3306A), Color(0xFF7E1D48), Color(0xFFFADCE8), Color(0xFFF0C4D6), Color(0xFFFDF3F7))),
  'lilas': ('Lilás', Cores(Color(0xFF6B4BA8), Color(0xFF46307A), Color(0xFFE6DCF7), Color(0xFFD5C8EC), Color(0xFFF7F3FD))),
  'azul': ('Azul', Cores(Color(0xFF1F5F99), Color(0xFF143F68), Color(0xFFD6E7F7), Color(0xFFBFD6EA), Color(0xFFF0F6FC))),
  'terra': ('Terracota', Cores(Color(0xFFA4471C), Color(0xFF713010), Color(0xFFFBE0D1), Color(0xFFEFCBB7), Color(0xFFFDF5F0))),
  'grafite': ('Grafite', Cores(Color(0xFF46525C), Color(0xFF2B343B), Color(0xFFDFE4E8), Color(0xFFCBD3D9), Color(0xFFF3F5F6))),
};

final corAfazeresProvider = Provider<String>((ref) {
  final c = ref.watch(estadoCuidarProvider.select((e) => e.secao('ajudas')['cor_afazeres']));
  return coresAfazeres.containsKey(c) ? '$c' : 'verde';
});

/// Pinta o que está dentro com a cor que a pessoa escolheu.
class ComMinhaCor extends ConsumerWidget {
  const ComMinhaCor({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Paleta(coresAfazeres[ref.watch(corAfazeresProvider)]!.$2, child: child);
}

class CoresTela extends ConsumerWidget {
  const CoresTela({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final minha = ref.watch(corAfazeresProvider), amostra = [...?ref.watch(afazeresProvider).valueOrNull?.doDia(ref.watch(hojeProvider))].take(2).toList();
    Widget bola(Color c, Color borda) => Container(width: 30, height: 30, margin: const EdgeInsets.only(right: 4), decoration: BoxDecoration(color: c, shape: BoxShape.circle, border: Border.all(color: borda)));
    return ComMinhaCor(
      child: TelaSimples('Cores dos afazeres', filhos: [
        Text('Toque em uma cor. A lista e o calendário mudam juntos, e só para você.', style: NBText.corpo),
        const SizedBox(height: 12),
        for (final e in coresAfazeres.entries)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(children: [
              ExcludeSemantics(child: Row(children: [bola(e.value.$2.forte, e.value.$2.forte), bola(e.value.$2.clara, e.value.$2.linha), bola(e.value.$2.fundo, e.value.$2.linha)])),
              const SizedBox(width: 6),
              Expanded(child: Resposta(e.value.$1, marcada: e.key == minha, onTap: () => tentar(() => ref.mudarAjuda('cor_afazeres', e.key)))),
            ]),
          ),
        GrupoAfazeres('Veja como fica', amostra),
        BotaoLargo('Pronto', tipo: TipoBotao.principal, onTap: () => Navigator.pop(context)),
      ]),
    );
  }
}
