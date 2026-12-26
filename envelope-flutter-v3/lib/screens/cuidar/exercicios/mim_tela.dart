import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/ref_firme.dart';
import '../../../core/cuidar/alimentos.dart' show junta;
import '../../../core/cuidar/exercicio/movimentos.dart' show regiao;
import '../../../core/cuidar/exercicio/perguntas.dart';
import '../../../core/cuidar/exercicio/evolucao.dart' show Retrato;
import '../../../core/providers/treino_provider.dart';
import '../../../core/services/aparelho_cuidar.dart';
import '../../../ui/theme/nb_theme.dart';
import '../pecas/folha.dart';
import '../pecas/linhas.dart';
import '../pecas/pecas.dart';
import 'acoes_treino.dart';
import 'aviso_treino.dart';
import 'entrevista.dart' show CartaoAjuda;
import 'folhas_treino.dart';
import 'ligacoes_treino.dart';
import 'navegacao.dart';

class SobreMim extends ConsumerWidget {
  const SobreMim(this.m, {super.key});
  final MeuTreino m;

  static String _inicial(String t) => t[0].toUpperCase() + t.substring(1);

  String _valor(PerguntaTreino p) {
    if (p.tipo == TipoPergunta.mente) {
      final v = m.perfil.mente;
      if (v.every((x) => x == null)) return 'Sem resposta';
      return m.perfil.peso >= 2 ? 'Semanas pesadas' : m.perfil.peso >= 1 ? 'Alguns dias difíceis' : 'Semanas tranquilas';
    }
    final l = m.perfil.r(p.id);
    if (p.tipo == TipoPergunta.corpo) return l.isEmpty ? 'Nada dói' : _inicial(junta([for (final x in l) regiao(x)]));
    return l.isEmpty ? 'Sem resposta' : junta([for (final x in l) p.nome(x)]);
  }

  Future<void> _liberou(BuildContext context, WidgetRef ref) async {
    ref = ref.firme;
    if (!m.perfil.alerta) return ref.mudarEntrevista({'medico_treino': false});
    final sim = await abrirFolha<bool>(context, 'O médico já liberou?', (c, _) => [
          Text('Os treinos começam leves. Siga os cuidados que o médico passou e pare se passar mal.', style: NBText.corpo),
          BotaoLargo('Sim, já conversei e fui liberado para treinar', tipo: TipoBotao.principal, onTap: () => Navigator.pop(c, true)),
          BotaoLargo('Ainda não', onTap: () => Navigator.pop(c)),
        ]);
    if (sim == true) ref.mudarEntrevista({'medico_treino': true});
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const TituloTreino('O que o app sabe sobre mim'),
        CartaoCuidar(filhos: [
          for (final (i, p) in perguntasTreino.indexed)
            Linha(_valor(p),
                texto: p.titulo,
                traco: i > 0,
                fim: TextButton(
                    onPressed: () {
                      ref.read(perguntaTreinoProvider.notifier).state = (n: i, so: true);
                      ref.irTreino(TelaTreino.pergunta);
                    },
                    child: Text('Mudar', semanticsLabel: 'Mudar: ${p.titulo}'))),
        ]),
        CartaoProtegido(m),
        if (m.perfil.temCaso)
          CartaoCuidar(cor: NBColors.ambarClaro, filhos: [
            Text(m.perfil.alerta ? 'Só a respiração está liberada.' : 'Treino leve liberado por você.', style: forte),
            BotaoLargo(m.perfil.alerta ? 'Já falei com um médico' : 'Voltar a proteger', onTap: () => _liberou(context, ref)),
          ]),
        const CartaoCuidar(titulo: 'Conversa entre os módulos', filhos: [LigacoesModulos()]),
        AvisoDiario(m),
        _Corpo(m),
        const CartaoAjuda('Precisa conversar com alguém? CVV, ligue 188. Gratuito, 24 horas.'),
        BotaoLargo('Refazer a descoberta do corpo', onTap: m.perfil.alerta ? null : () => ref.irTreino(TelaTreino.descobre)),
        BotaoLargo('Refazer a entrevista', onTap: () {
          ref.read(perguntaTreinoProvider.notifier).state = (n: 0, so: false);
          ref.irTreino(TelaTreino.pergunta);
        }),
        TextButton(onPressed: () => abrirEndereco('https://repdb.co'), child: const Text('Exercise data by RepDB (repdb.co)')),
      ]);
}

/// Medidas, fotos e peso: só se a pessoa quiser.
class _Corpo extends ConsumerWidget {
  const _Corpo(this.m);
  final MeuTreino m;
  static const _itens = [
    ('med', 'Medidas com fita', 'Cintura, braço e coxa, uma vez por mês'), ('foto', 'Fotos', 'Ficam só no seu celular'),
    ('peso', 'Peso', 'Muda por muitos motivos. Sozinho, diz pouco'),
  ];

  Future<void> _apagar(BuildContext context, WidgetRef ref) async {
    ref = ref.firme;
    final sim = await abrirFolha<bool>(context, 'Apagar medidas e fotos?', (c, _) => [
          Text('Não dá para desfazer. Seus treinos continuam guardados.', style: NBText.corpo),
          BotaoLargo('Apagar', onTap: () => Navigator.pop(c, true)),
          BotaoLargo('Cancelar', tipo: TipoBotao.principal, onTap: () => Navigator.pop(c)),
        ]);
    if (sim != true) return;
    await ref.read(aparelhoProvider).apagarFotos(pastas: const ['evolucao']);
    ref.invalidate(fotosEvolucaoProvider);
    ref.mudarTreino({
      'quer': {'med': false, 'foto': false, 'peso': false},
      'retr': [for (final r in m.retratos) Retrato(semana: r.semana, mente: r.mente, dia: r.dia).json],
    });
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => CartaoCuidar(titulo: 'Acompanhar o corpo', filhos: [
        for (final (k, n, s) in _itens) Chave(n, s, ligada: m.quer[k]!, onMudou: (v) => ref.mudarTreino({'quer': {...m.quer, k: v}})),
        BotaoLargo('Apagar medidas e fotos', onTap: () => _apagar(context, ref)),
      ]);
}

/// Caminhos das fotos da evolução guardadas neste celular.
final fotosEvolucaoProvider = FutureProvider.autoDispose<List<String>>((ref) => ref.watch(aparelhoProvider).fotosEvolucao());
