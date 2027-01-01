import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/afazeres_provider.dart';
import '../../core/providers/guia_provider.dart';
import '../../ui/theme/nb_theme.dart';
import '../afazeres/pecas_afazeres.dart' show GrupoAfazeres;
import '../cuidar/pecas/tela_simples.dart';
import '../sheets/comum.dart' show avisar;
import 'passo_afazer.dart';
import 'passo_agora.dart';

/// Tudo em ordem de hora. Tocar marca ou desmarca.
class DiaInteiro extends ConsumerWidget {
  const DiaInteiro({super.key});

  /// Os afazeres se destacam do resto do dia.
  static Widget _fundo(PassoGuia p, Widget linha) => p.afazer.isEmpty
      ? linha
      : Container(margin: const EdgeInsets.symmetric(vertical: 4), padding: const EdgeInsets.symmetric(horizontal: 8), decoration: BoxDecoration(color: NBColors.verdeClaro, borderRadius: BorderRadius.circular(14)), child: linha);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final e = ref.watch(guiaProvider);
    if (e == null) return const TelaSimples('Meu dia inteiro', filhos: []);
    final a = ref.watch(afazeresProvider).valueOrNull, feitos = a?.feitosEm(e.dia) ?? const <Afazer>[], fora = e.foraDoGuia;
    void toca(PassoGuia p) {
      final x = e.afazeres.where((y) => y.chave == p.afazer).firstOrNull;
      if (x != null) {
        ref.fezAfazer(p, x);
        return;
      }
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
        for (final (i, p) in e.passos.indexed) _fundo(p,
          Semantics(
            checked: e.d.fim[p.chave] == 'fez',
            child: Linha('${horaDita(p.inicio)}  ${p.titulo}',
                traco: i > 0 && p.afazer.isEmpty && e.passos[i - 1].afazer.isEmpty,
                texto: p.afazer.isNotEmpty ? 'Dos seus afazeres' : e.d.fim[p.chave] == 'nao' ? 'Hoje não' : p.refeicao ? p.texto : p.minutos > 0 ? duracaoDita(p.minutos) : '',
                inicio: RostoGuia(p.quem, tamanho: 38),
                fim: Icone(e.d.fim[p.chave] == 'fez' ? 'ok' : 'mais', cor: e.d.fim[p.chave] == 'fez' ? NBColors.verde : NBColors.tintaSuave),
                onTap: () => toca(p)),
          )),
      ]),
      GrupoAfazeres('Afazeres feitos hoje', feitos),
      if (fora.isNotEmpty)
        CartaoCuidar(titulo: 'Na lista, se der', filhos: [
          for (final x in fora) Padding(padding: const EdgeInsets.only(bottom: 4), child: Text(x.texto, style: forte)),
          Text(e.r.afazeresNoGuia ? 'Não couberam no dia. Sem cobrança.' : 'Os afazeres estão fora do guia.', style: apoio),
        ]),
      if (e.pratos.isEmpty) const Nota('As refeições aparecem aqui quando o seu plano alimentar estiver pronto.'),
    ]);
  }
}
