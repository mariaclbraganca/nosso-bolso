import 'package:flutter/material.dart';
import '../../core/plano/fatura_cartao.dart';
import '../../ui/theme/nb_theme.dart';
import '../cuidar/pecas/linhas.dart';
import '../cuidar/pecas/pecas.dart';

/// Em quantas vezes foi no crédito, com botões grandes de mais e menos.
class EscolhaVezes extends StatelessWidget {
  const EscolhaVezes(this.vezes, {super.key, required this.total, required this.onMudou});
  final int vezes;
  final double total;
  final ValueChanged<int> onMudou;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const SizedBox(height: 10),
        Text('Em quantas vezes?', style: forte),
        const SizedBox(height: 6),
        Row(children: [
          BotaoRedondo('menos', dica: 'Menos vezes', cor: NBColors.verdeClaro, onTap: vezes > 1 ? () => onMudou(vezes - 1) : null),
          Expanded(child: Text(vezes == 1 ? 'Uma vez só' : '$vezes vezes de ${brl(valorParcela(total, vezes))}', textAlign: TextAlign.center, style: forte)),
          BotaoRedondo('mais', dica: 'Mais vezes', cor: NBColors.verdeClaro, onTap: vezes < 24 ? () => onMudou(vezes + 1) : null),
        ]),
      ]);
}
