import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/cuidar/exercicio/movimentos.dart';
import '../../../core/cuidar/exercicio/protecao.dart';
import '../../../core/providers/ref_firme.dart';
import '../../../core/providers/treino_provider.dart';
import '../../../ui/theme/nb_theme.dart';
import '../pecas/folha.dart';
import '../pecas/linhas.dart';
import '../pecas/pecas.dart';
import 'acoes_treino.dart';
import 'navegacao.dart';

/// O movimento usa uma parte que a pessoa marcou com dor: quem decide é ela.
Future<bool> perguntarDaDor(BuildContext context, WidgetRef ref, MeuTreino m, String titulo, List<String> partes) async {
  ref = ref.firme;
  final r = await abrirFolha<String>(context, titulo, (c, _) => [
        Text('Usa ${nomesDasPartes(partes)}. Você me contou que dói aí.', style: NBText.corpo),
        const SizedBox(height: 6),
        Text('Pode tentar devagar. Se doer, pare na hora.', style: forte),
        BotaoLargo('Tentar com cuidado', tipo: TipoBotao.principal, onTap: () => Navigator.pop(c, 'vai')),
        BotaoLargo('Não dói mais', onTap: () => Navigator.pop(c, 'passou')),
        BotaoLargo('Escolher outro', onTap: () => Navigator.pop(c)),
      ]);
  if (r == 'passou') await ref.naoDoiMais(m, partes);
  return r != null;
}

/// Abre a aula do Ultrax; antes, pergunta o que for preciso. Devolve true se abriu.
Future<bool> abrirAulaUltrax(BuildContext context, WidgetRef ref, MeuTreino m, String mov) async {
  final p = protecaoDe(mov, m.perfil, m.dia), nome = movimentos[mov]!.nome, r = ref.firme;
  if (p.cuidado == Cuidado.fechado) return false;
  if (p.cuidado == Cuidado.dor && !await perguntarDaDor(context, ref, m, nome, p.partes)) return false;
  if (p.cuidado == Cuidado.cadeira && context.mounted) {
    final tem = await abrirFolha<bool>(context, nome, (c, _) => [
          Text('Este movimento pede uma cadeira firme, encostada na parede. Você tem uma por perto?', style: NBText.corpo),
          BotaoLargo('Tenho uma cadeira', tipo: TipoBotao.principal, onTap: () => Navigator.pop(c, true)),
          BotaoLargo('Escolher outro', onTap: () => Navigator.pop(c)),
        ]);
    if (tem != true) return false;
    r.mudarEntrevista({'casa': [for (final x in m.perfil.r('casa')) if (x != 'chao') x, 'cad']});
  }
  r.read(aulaUltraxProvider.notifier).state = (mov: mov, volta: r.read(telaTreinoProvider));
  r.irTreino(TelaTreino.ultrax);
  return true;
}
