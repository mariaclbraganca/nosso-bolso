import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/ref_firme.dart';
import '../../../core/cuidar/exercicio/escolha_treino.dart';
import '../../../core/cuidar/horarios.dart';
import '../../../core/providers/treino_provider.dart';
import '../../../ui/theme/nb_theme.dart';
import '../pecas/folha.dart';
import '../pecas/linhas.dart';
import '../pecas/pecas.dart';
import 'acoes_treino.dart';
import 'entrevista.dart' show CartaoAjuda;
import 'folhas_treino.dart' show ligar;
import 'navegacao.dart';
import 'pecas_treino.dart';

/// Duas semanas chegando sem ânimo: a Sweet pergunta com cuidado, uma vez.
/// Ninguém da família fica sabendo.
class SemanasDificeis extends ConsumerWidget {
  const SemanasDificeis(this.m, {super.key});
  final MeuTreino m;

  void _visto(WidgetRef ref) => ref.mudarTreino({'dificil_em': chaveDia(m.agora)});

  void _leve(WidgetRef ref) {
    _visto(ref);
    ref.chegar('animo');
    ref.read(sugestaoProvider.notifier).state = const Sugestao('respirar', 'costas', 3, ['Você pediu algo leve. Três minutos bastam.']);
  }

  Future<void> _procurar(BuildContext context, WidgetRef ref) async {
    ref = ref.firme;
    final leve = await abrirFolha<bool>(context, 'Por onde começar', (c, _) => [
          Text('Posto de saúde (UBS): peça acolhimento em saúde mental. É gratuito.', style: NBText.corpo),
          const SizedBox(height: 6),
          Text('CAPS: atende sem encaminhamento quando está difícil dar conta do dia.', style: NBText.corpo),
          const SizedBox(height: 6),
          Text('CVV, 188: para conversar agora.', style: NBText.corpo),
          BotaoLargo('Ligar 188', onTap: () => ligar('188')),
          BotaoLargo('Hoje quero algo leve', tipo: TipoBotao.principal, onTap: () => Navigator.pop(c, true)),
          BotaoLargo('Fechar', onTap: () => Navigator.pop(c)),
        ]);
    if (leve == true) _leve(ref);
  }

  Future<void> _contar(BuildContext context) => abrirFolha(context, 'Um jeito de começar', (c, _) => [
        CartaoCuidar(cor: NBColors.verdeClaro, filhos: [
          Text('"Não ando muito bem nas últimas semanas. Não precisa resolver nada, só queria que você soubesse."', style: NBText.corpo),
        ]),
        Text('Você escolhe quando, para quem e se quer. O app não envia nada.', style: NBText.corpo),
        BotaoLargo('Fechar', onTap: () => Navigator.pop(c)),
      ]);

  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        TituloTreino('Posso falar uma coisa com você?', onVoltar: () => Navigator.of(context).maybePop()),
        const FalaCuidar.sweet('Nas últimas duas semanas, quase todo dia você chegou sem ânimo. Fiquei pensando em você.'),
        CartaoCuidar(filhos: [
          Text('Não sei o motivo, e você não precisa me contar. Mas quando dura assim, conversar com um profissional ajuda de verdade.', style: NBText.corpo),
          const SizedBox(height: 6),
          Text('Só você está vendo isto. Ninguém da família foi avisado.', style: apoio),
        ]),
        OpcaoTreino('Quero ajuda para procurar alguém', onTap: () => _procurar(context, ref)),
        OpcaoTreino('Quero contar para alguém de casa', onTap: () => _contar(context)),
        OpcaoTreino('Hoje só quero algo leve', onTap: () => _leve(ref)),
        OpcaoTreino('Estou bem, foi só uma fase', onTap: () {
          _visto(ref);
          ref.irHoje();
        }),
        const CartaoAjuda('Precisa falar agora? CVV, ligue 188. Gratuito, 24 horas. Se houver risco de se machucar, ligue 192 ou vá a um pronto-socorro.'),
      ]);
}
