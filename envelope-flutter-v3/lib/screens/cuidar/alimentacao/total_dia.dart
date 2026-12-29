import 'package:flutter/material.dart';
import '../../../core/providers/comida_provider.dart';
import '../pecas/linhas.dart';
import '../pecas/pecas.dart';

/// A soma do dia, só para quem pediu para ver. Sem meta e sem aviso de que passou.
class TotalDoDia extends StatelessWidget {
  const TotalDoDia(this.m, {super.key});
  final MinhaComida m;

  @override
  Widget build(BuildContext context) {
    final t = m.contaHoje;
    if (!m.calorias || t.kcal <= 0) return const SizedBox.shrink();
    return CartaoCuidar(meio: true, filhos: [
      Text('Hoje, até agora', style: apoio),
      Text('Cerca de ${t.valor} calorias', textAlign: TextAlign.center, style: grande),
      Text('${t.varia}${t.falta ? '. Falta contar o que não conheço' : ''}', textAlign: TextAlign.center, style: apoio),
    ]);
  }
}
