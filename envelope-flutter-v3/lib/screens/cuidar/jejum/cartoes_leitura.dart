import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/cuidar/jejum_textos.dart';
import '../../../ui/theme/nb_theme.dart';
import '../pecas/folha.dart';
import '../pecas/icone.dart';
import '../pecas/pecas.dart';
import 'navegacao.dart';

Future<void> abrirLeitura(BuildContext context, int k) {
  final l = leiturasJejum[k];
  return abrirFolha(context, l.titulo, (c, _) => [
        Center(child: Padding(padding: const EdgeInsets.all(8), child: Icone(l.icone, tamanho: 56, cor: NBColors.verde))),
        Text(l.texto, style: NBText.corpo),
        const SizedBox(height: 10),
        Text(l.mais, style: NBText.corpo),
        BotaoLargo('Entendi', tipo: TipoBotao.principal, onTap: () => Navigator.pop(c)),
      ]);
}

/// Fila de leituras curtas.
class ParaLer extends ConsumerWidget {
  const ParaLer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => CartaoCuidar(
        titulo: 'Para ler',
        icone: 'livro',
        onAbrir: () => ref.irJejum(TelaJejum.aprender),
        filhos: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            child: IntrinsicHeight(
              child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                for (final (k, l) in leiturasJejum.indexed)
                  Padding(
                    padding: const EdgeInsets.only(right: 10),
                    child: Semantics(
                      button: true,
                      child: Material(
                        color: CorCuidar.leituras[k],
                        borderRadius: BorderRadius.circular(16),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () => abrirLeitura(context, k),
                          child: Container(
                            width: 132,
                            constraints: const BoxConstraints(minHeight: 138),
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Icone(l.icone, tamanho: 34),
                                const SizedBox(height: 12),
                                Text(l.titulo, style: NBText.rotulo.copyWith(fontSize: 16, height: 1.25, fontWeight: FontWeight.w700)),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ]),
            ),
          ),
        ],
      );
}

class DicaDoDia extends StatefulWidget {
  const DicaDoDia({super.key});

  @override
  State<DicaDoDia> createState() => _DicaDoDiaState();
}

class _DicaDoDiaState extends State<DicaDoDia> {
  var _k = DateTime.now().day % dicasJejum.length;

  @override
  Widget build(BuildContext context) {
    final (titulo, texto) = dicasJejum[_k];
    return CartaoCuidar(cor: const Color(0xFFFFF8E3), titulo: titulo, filhos: [
      Text(texto, style: NBText.corpo),
      Align(
        alignment: Alignment.centerLeft,
        child: LinkCuidar('Outra dica', onTap: () => setState(() => _k = (_k + 1) % dicasJejum.length)),
      ),
    ]);
  }
}

/// Aba Aprender.
class AprenderJejum extends StatelessWidget {
  const AprenderJejum({super.key});

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const TopoJejum('Aprender'),
        for (final (k, l) in leiturasJejum.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Material(
              color: CorCuidar.leituras[k],
              borderRadius: BorderRadius.circular(20),
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () => abrirLeitura(context, k),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(children: [
                    Icone(l.icone, tamanho: 34),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(l.titulo, style: NBText.rotulo.copyWith(fontSize: 16, fontWeight: FontWeight.w700)),
                        Text('${l.texto.split('. ').first.replaceAll(RegExp(r'\.$'), '')}.', style: NBText.corpo.copyWith(fontSize: 14)),
                      ]),
                    ),
                    const Icone('vai'),
                  ]),
                ),
              ),
            ),
          ),
        const DicaDoDia(),
      ]);
}
