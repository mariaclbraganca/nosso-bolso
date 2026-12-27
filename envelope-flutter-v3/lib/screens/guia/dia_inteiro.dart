import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/guia_provider.dart';
import '../../ui/theme/nb_theme.dart';
import '../cuidar/pecas/tela_simples.dart';
import '../sheets/comum.dart' show avisar;
import 'passo_agora.dart';

/// Tudo em ordem de hora. Tocar marca ou desmarca.
class DiaInteiro extends ConsumerWidget {
  const DiaInteiro({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final e = ref.watch(guiaProvider);
    if (e == null) return const TelaSimples('Meu dia inteiro', filhos: []);
    void toca(PassoGuia p) {
      if (e.d.acabou(p.chave)) {
        ref.mudarGuia((d) => d.voltar(p.chave));
      } else {
        avisar('Feito.', desfazer: p.refeicao ? ref.comi(p.chave) : ref.mudarGuia((d) => d.terminar(p.chave, 'fez')));
      }
    }

    return TelaSimples('Meu dia inteiro', filhos: [
      Text('Toque no que você já fez. O que passou não vira dívida.', style: apoio),
      const SizedBox(height: 12),
      CartaoCuidar(filhos: [
        for (final (i, p) in e.passos.indexed)
          Semantics(
            checked: e.d.fim[p.chave] == 'fez',
            child: Linha('${horaDita(p.inicio)}  ${p.titulo}',
                traco: i > 0,
                texto: e.d.fim[p.chave] == 'nao' ? 'Hoje não' : p.refeicao ? p.texto : p.minutos > 0 ? duracaoDita(p.minutos) : '',
                inicio: RostoGuia(p.quem, tamanho: 38),
                fim: Icone(e.d.fim[p.chave] == 'fez' ? 'ok' : 'mais', cor: e.d.fim[p.chave] == 'fez' ? NBColors.verde : NBColors.tintaSuave),
                onTap: () => toca(p)),
          ),
      ]),
      if (e.pratos.isEmpty) const Nota('As refeições aparecem aqui quando o seu plano alimentar estiver pronto.'),
    ]);
  }
}
