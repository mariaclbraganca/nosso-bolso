import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/cuidar/exercicio/corda.dart';
import '../../../../core/providers/treino_provider.dart';
import '../../../../ui/theme/nb_theme.dart';
import '../../../sheets/comum.dart' show avisar;
import '../../pecas/tela_simples.dart';
import '../ultrax_fala.dart';
import 'ceu_corda.dart';
import 'corda_tela.dart';

class BolaCorda extends StatelessWidget {
  const BolaCorda(this.i, {super.key});
  final int i;

  @override
  Widget build(BuildContext context) => Container(width: 34, height: 34, decoration: BoxDecoration(shape: BoxShape.circle, color: Color(lugaresDaCorda[i].cor), border: Border.all(color: const Color(0x801A2420), width: 1.5)));
}

/// Todos os lugares, do quintal para cima. Tocar num lugar visitado usa a corda dele.
class MapaCorda extends ConsumerWidget {
  const MapaCorda({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.watch(meuTreinoProvider)?.corda ?? Corda.de(null);
    return TelaSimples('Mapa da viagem', filhos: [
      const FalaUltrax('Cada lugar tem uma corda. Toque em um lugar que você já visitou para usar a corda dele.'),
      for (var i = lugaresDaCorda.length - 1; i >= 0; i--) _Lugar(i, c, () {
        ref.mudarCorda(c, {'cor': i});
        avisar('Corda ${lugaresDaCorda[i].corda.toLowerCase()} escolhida.');
      }),
    ]);
  }
}

class _Lugar extends StatelessWidget {
  const _Lugar(this.i, this.c, this.onTap);
  final int i;
  final Corda c;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = lugaresDaCorda[i], foi = i <= c.lugar, aqui = i == c.lugar, usa = foi && i == c.cor;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Semantics(
        button: foi,
        selected: usa,
        child: Material(
          color: NBColors.cartao,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: BorderSide(color: aqui ? NBColors.ambarBarra : NBColors.linha, width: aqui ? 3 : 1.5)),
          child: InkWell(
            onTap: foi ? onTap : null,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(children: [
                Opacity(
                  opacity: foi ? 1 : .35,
                  child: ClipRRect(borderRadius: BorderRadius.circular(12), child: SizedBox(width: 76, height: 64, child: FittedBox(fit: BoxFit.cover, child: SizedBox(width: 280, height: 236, child: CustomPaint(painter: CeuDaCorda(i, () => 0)))))),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(l.nome, style: forte.copyWith(fontSize: 17)),
                    Text(aqui ? 'Você está aqui' : foi ? 'Visitado' : 'Faltam ${l.estrelas - c.estrelas} estrelas', style: apoio),
                    if (foi) Text(usa ? 'Usando a corda ${l.corda.toLowerCase()}' : 'Corda ${l.corda.toLowerCase()}', style: apoio.copyWith(fontWeight: usa ? FontWeight.w700 : null)),
                  ]),
                ),
                if (foi) BolaCorda(i),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
