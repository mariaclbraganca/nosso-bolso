import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/cuidar/alimentos.dart' show junta;
import '../../../core/cuidar/exercicio/movimentos.dart' show regiao;
import '../../../core/cuidar/exercicio/perguntas.dart';
import '../../../core/providers/treino_provider.dart';
import '../../../ui/theme/nb_theme.dart';
import '../pecas/linhas.dart';
import '../pecas/pecas.dart';
import 'folhas_treino.dart' show conversaComMedico, ligar;
import 'navegacao.dart';

/// "Foi isso que entendi".
class EntendiTreino extends ConsumerWidget {
  const EntendiTreino(this.m, {super.key});
  final MeuTreino m;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = m.perfil, obj = p.primeira('obj'), dores = p.r('dores');
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TituloTreino('Foi isso que entendi', onVoltar: () => ref.irTreino(TelaTreino.pergunta)),
      const FalaCuidar.sweet('Me corrija se eu errei alguma coisa.'),
      CartaoCuidar(filhos: [
        Pontos([
          obj == null ? 'Você ainda não disse o motivo, e tudo bem.' : 'O que importa: ${perguntaDe('obj').nome(obj).toLowerCase()}.',
          if (p.sentadoDemais) 'Seu corpo passa muito tempo sentado. Pausas curtas entram no plano.',
          p.tem('forca', '2') ? 'Você já faz força na semana. Falta cobrir o corpo todo.' : 'Fazer força duas vezes por semana é o nosso primeiro alvo.',
          if (p.peso >= 1) 'Sua cabeça pede espaço para descansar.',
          dores.isEmpty ? 'Nenhuma dor para proteger agora.' : 'Vou proteger: ${junta([for (final x in dores) regiao(x)])}.',
        ]),
      ]),
      if (p.alerta)
        CartaoCuidar(titulo: 'Um cuidado antes', cor: NBColors.ambarClaro, filhos: [
          // Diz qual resposta pede o cuidado: sem isso a pessoa corrige a errada.
          Text('Você marcou: ${junta([for (final k in p.casos) perguntaDe('saude').nome(k).toLowerCase()])}.', style: forte),
          Text('Por isso, converse com um médico antes de treinar. Até lá, a respiração está liberada.', style: NBText.corpo),
          const SizedBox(height: 6),
          Text('Dor no peito ou falta de ar forte agora? Ligue 192.', style: forte),
          BotaoLargo('Ligar 192', onTap: () => ligar('192')),
          BotaoLargo('Mudar esta resposta', onTap: () {
            ref.read(perguntaTreinoProvider.notifier).state = (n: perguntasTreino.indexWhere((x) => x.id == 'saude'), so: true);
            ref.irTreino(TelaTreino.pergunta);
          }),
          BotaoLargo('Já falei com um médico', onTap: () => conversaComMedico(context, ref, p)),
        ]),
      BotaoLargo('É isso mesmo', tipo: TipoBotao.principal, onTap: () => ref.irTreino(p.alerta ? TelaTreino.comeco : TelaTreino.descobre)),
      BotaoLargo('Corrigir', onTap: () {
        ref.read(perguntaTreinoProvider.notifier).state = (n: 0, so: false);
        ref.irTreino(TelaTreino.pergunta);
      }),
    ]);
  }
}
