import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/ref_firme.dart';
import '../../../core/cuidar/exercicio/guia.dart';
import '../../../core/cuidar/exercicio/movimentos.dart';
import '../../../core/providers/treino_provider.dart';
import '../../../ui/theme/nb_theme.dart';
import '../pecas/folha.dart';
import '../pecas/pecas.dart';
import 'acoes_treino.dart';
import 'folhas_treino.dart';
import 'pecas_treino.dart';

/// "Senti dor" no meio do treino: separa cansaço, dor e urgência.
Future<void> sentiuDor(BuildContext context, WidgetRef ref, MeuTreino m, GuiaTreino g) async {
  ref = ref.firme;
  final oque = await abrirFolha<String>(context, 'O que você sentiu?', (c, _) => [
        OpcaoTreino('Cansaço no músculo', sub: 'Queima, mas melhora ao parar', onTap: () => Navigator.pop(c, 'cansaco')),
        OpcaoTreino('Dor', sub: 'Fisgada, pontada ou na articulação', onTap: () => Navigator.pop(c, 'dor')),
        OpcaoTreino('Dor no peito, falta de ar forte ou tontura', onTap: () => Navigator.pop(c, 'mal')),
        BotaoLargo('Foi engano, continuar', onTap: () => Navigator.pop(c)),
      ]);
  if (oque == null || !context.mounted) return;
  if (oque == 'cansaco') return g.cansou();
  if (oque == 'mal') {
    if (await folhaPassandoMal(context) == true && context.mounted) g.encerrar();
    return;
  }
  final parte = await folhaOndeDoeu(context);
  if (parte == null || !context.mounted) return;
  final saiu = g.passo.m.nome;
  ref.protegerDor(m, parte);
  final novo = g.trocar(dor: parte);
  if (novo == null) return g.encerrar();
  final parar = await abrirFolha<bool>(context, '$saiu saiu de hoje', (c, _) => [
        Text('Vou proteger ${regiao(parte)} nos próximos dias, até você me dizer que passou.', style: NBText.corpo),
        const SizedBox(height: 6),
        Text('Se a dor continuar forte, procure um médico.', style: NBText.corpo),
        BotaoLargo('Continuar com ${movimentos[novo]!.nome}', tipo: TipoBotao.principal, onTap: () => Navigator.pop(c)),
        BotaoLargo('Parar por hoje', onTap: () => Navigator.pop(c, true)),
      ]);
  if (parar == true && context.mounted) g.encerrar();
}
