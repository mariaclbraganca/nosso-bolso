import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/cuidar/exercicio/movimentos.dart';
import '../../../core/providers/treino_provider.dart';
import '../../../ui/theme/nb_theme.dart';
import '../pecas/folha.dart';
import '../pecas/icone.dart';
import '../pecas/linhas.dart';
import '../pecas/pecas.dart';
import 'aulas_ultrax.dart';
import 'folhas_treino.dart';
import 'midia_tela.dart';
import 'navegacao.dart';
import 'pecas_treino.dart';
import 'treino_de_hoje.dart';

const _comoSobe = 'Primeiro crescem as repetições. Quando o movimento firma, o app propõe o próximo. Se ficar difícil por dois treinos, ele alivia.';

class TrilhasTreino extends ConsumerWidget {
  const TrilhasTreino(this.m, {super.key});
  final MeuTreino m;

  int _onde(int i) {
    final t = trilhas[i], g = passosDoGrupo[t.chave];
    final k = g == null ? 0 : t.movs.indexOf(g[m.ad.passo(t.chave)]);
    return k < 0 ? 0 : k;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const TituloTreino('Suas trilhas'),
        const FalaCuidar.happy('Seis caminhos para o corpo todo. Você sobe quando o corpo pedir.'),
        IrAoTreinoDeHoje(m),
        if (!m.perfil.alerta) const AulasECaminhada(),
        CartaoCuidar(titulo: 'Yoga em vídeo', filhos: [
          Text('Yoga com professora, em português.', style: NBText.corpo),
          BotaoLargo('Ver as aulas', onTap: () => ref.irTreino(TelaTreino.aulas)),
        ]),
        for (final (n, t) in trilhas.indexed)
          CartaoCuidar(titulo: t.nome, filhos: [
            Text(t.texto, style: apoio),
            for (final (i, nome) in t.passos.indexed)
              Linha(nome,
                  traco: i > 0,
                  texto: t.movs[i] == null ? 'Ainda não entra no treino' : null,
                  inicio: t.movs[i] != null ? Miniatura(t.movs[i]!, ultima: true) : const SizedBox(width: 64, child: Center(child: Icone('chama', cor: NBColors.linha))),
                  selo: t.movs[i] == null ? null : i == _onde(n) ? const Selo('Você está aqui') : i < _onde(n) ? const Selo('Feito') : null,
                  fim: const Icone('vai', cor: NBColors.tintaSuave),
                  onTap: () => t.movs[i] != null
                      ? folhaMovimento(context, ref, m, t.movs[i]!, titulo: '${t.nome}: $nome', nota: _comoSobe)
                      : abrirFolha(context, '${t.nome}: $nome', (c, _) => [
                            Text('A aula deste passo ainda vai ser feita. Até lá, ele não entra no seu treino.', style: NBText.corpo),
                            const SizedBox(height: 6),
                            Text(_comoSobe, style: apoio),
                            BotaoLargo('Fechar', onTap: () => Navigator.pop(c)),
                          ])),
          ]),
      ]);
}
