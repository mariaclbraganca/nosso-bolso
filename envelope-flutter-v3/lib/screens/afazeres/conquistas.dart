import 'package:flutter/material.dart';
import '../../core/providers/afazeres_provider.dart';
import '../../ui/theme/nb_theme.dart';
import '../cuidar/pecas/tela_simples.dart';

/// Os marcos da pessoa e o que a casa fez junto. Nunca compara pessoas.
class Conquistas extends StatelessWidget {
  const Conquistas(this.a, this.hoje, {super.key});
  final Afazeres a;
  final DateTime hoje;

  @override
  Widget build(BuildContext context) {
    final c = Paleta.de(context), n = a.sequencia, px = a.proximoMarco, casa = a.casaNoMes(hoje), meta = Afazeres.metaDaCasa(casa);
    Widget medalha(int m) => Semantics(
          label: '$m dias: ${n >= m ? 'conquistado' : 'ainda não'}',
          excludeSemantics: true,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 58,
              height: 58,
              alignment: Alignment.center,
              decoration: BoxDecoration(shape: BoxShape.circle, color: n >= m ? c.forte : NBColors.cartao, border: Border.all(color: n >= m ? c.forte : c.linha, width: 2.5)),
              child: n >= m ? const Icone('ok', tamanho: 28, cor: Colors.white) : FittedBox(child: Text('$m', style: grande.copyWith(color: NBColors.tintaSuave))),
            ),
            const SizedBox(height: 4),
            Text('$m dias', style: apoio),
          ]),
        );
    // Os de 200 e 365 só aparecem quando os de antes já foram.
    final mostra = [for (final m in marcos) if (m <= 100 || m <= n || m == px) m];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      CartaoCuidar(titulo: 'Suas conquistas', filhos: [
        LayoutBuilder(builder: (_, m) => Wrap(runSpacing: 12, children: [for (final x in mostra) SizedBox(width: m.maxWidth / 3 - .1, child: medalha(x))])),
        const SizedBox(height: 10),
        if (px != null) Text('${px - n == 1 ? 'Falta 1 dia' : 'Faltam ${px - n} dias'} para a próxima, sem pressa.', style: apoio),
        Text('Mais dias seguidos até hoje: ${a.maisSeguidos}.', style: apoio),
      ]),
      CartaoCuidar(titulo: 'A casa junta, neste mês', filhos: [
        ExcludeSemantics(
          child: ClipRRect(borderRadius: BorderRadius.circular(8), child: LinearProgressIndicator(value: casa / meta, minHeight: 16, color: c.forte, backgroundColor: c.clara)),
        ),
        const SizedBox(height: 8),
        Text('$casa de $meta coisas feitas', style: forte),
        Text('Aqui entra só o número: o que cada pessoa faz para si continua só dela.', style: apoio),
      ]),
    ]);
  }
}
