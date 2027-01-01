import 'package:flutter/material.dart';
import '../../core/providers/afazeres_provider.dart';
import '../../ui/theme/nb_theme.dart';
import '../cuidar/pecas/tela_simples.dart';
import 'acoes.dart';

/// Um dia do calendário: claro com uma ou duas coisas feitas, forte com três
/// ou mais. O número diz quantas, para não depender só da cor.
class DiaCelula extends StatelessWidget {
  const DiaCelula(this.a, this.dia, {super.key, required this.hoje, required this.marcado, required this.onTap});
  final Afazeres a;
  final DateTime dia, hoje;
  final bool marcado;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = Paleta.de(context), n = a.feitosEm(dia).length, tem = n > 0 || a.dias.contains(dia), muito = n > 2, falta = dia.isBefore(hoje) ? 0 : a.doDia(dia).length, letra = muito ? Colors.white : NBColors.tinta;
    return Semantics(
      button: true,
      selected: marcado,
      label: '${dia.day} de ${meses[dia.month - 1]}: ${quantos(n, 'coisa feita', 'coisas feitas')}${falta > 0 ? ', $falta para fazer' : ''}',
      excludeSemantics: true,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(2),
        child: Material(
          key: ValueKey('dia-${dia.day}-${dia.month}'),
          color: muito ? c.forte : tem ? c.clara : NBColors.cartao,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: marcado ? const BorderSide(color: NBColors.tinta, width: 2.5) : dia == hoje ? BorderSide(color: c.forte, width: 2) : BorderSide.none),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: onTap,
            child: SizedBox(
              height: 52,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Padding(
                  padding: const EdgeInsets.all(2),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Text('${dia.day}', style: forte.copyWith(color: letra)),
                    if (tem)
                      Row(mainAxisSize: MainAxisSize.min, children: [
                        Icone('ok', tamanho: 13, cor: muito ? Colors.white : c.funda),
                        if (n > 0) Text('$n', style: apoio.copyWith(fontSize: 13, height: 1.1, color: muito ? Colors.white : c.funda)),
                      ])
                    else if (falta > 0)
                      Container(width: 7, height: 7, margin: const EdgeInsets.only(top: 3), decoration: BoxDecoration(shape: BoxShape.circle, color: c.forte)),
                  ]),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
