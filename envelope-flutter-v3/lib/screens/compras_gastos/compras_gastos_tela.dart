import 'package:flutter/material.dart';
import '../../ui/unicorn/unicorn.dart';
import '../cuidar/pecas/tela_simples.dart';
import 'acaba_tela.dart';
import 'eventual_tela.dart';
import 'repete_tela.dart';

/// Os três jeitos de gasto que variam. Fica em Planejar.
class ComprasGastosTela extends StatelessWidget {
  const ComprasGastosTela({super.key});

  @override
  Widget build(BuildContext context) => TelaSimples('Compras e gastos', filhos: [
        const GuiaFala(UnicornType.astrix, 'Três jeitos de gasto. Cada um se olha de um modo.',
            mais: 'Sabonete e ração acabam e vocês compram de novo. Lanche e posto se repetem no mês. Pneu e presente aparecem de vez em quando. Toque em um.'),
        BotaoGrande('Acaba e a gente repõe', 'Quando comprar de novo', icone: 'etiqueta', onTap: () => abrirTela(context, const AcabaTela())),
        BotaoGrande('Se repete no mês', 'Quantas vezes e quanto soma', icone: 'dias', onTap: () => abrirTela(context, const RepeteTela())),
        BotaoGrande('Aparece de vez em quando', 'Quanto dá por mês', icone: 'estrela', onTap: () => abrirTela(context, const EventualTela())),
        const Nota('Comida fica na Despensa. Contas fixas e gás ficam em Contas.'),
      ]);
}
