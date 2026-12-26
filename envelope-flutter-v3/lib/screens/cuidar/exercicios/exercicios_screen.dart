import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/cuidar/exercicio/aula.dart';
import '../../../core/providers/cuidar_provider.dart';
import '../../../core/providers/treino_provider.dart';
import '../../../ui/theme/nb_theme.dart';
import '../pecas/pecas.dart';
import 'aulas_tela.dart';
import 'comeco.dart';
import 'descoberta.dart';
import 'entendi.dart';
import 'entrevista.dart';
import 'evolucao_tela.dart';
import 'hoje_treino.dart';
import 'mapa_corpo.dart';
import 'mim_tela.dart';
import 'navegacao.dart';
import 'retrato_tela.dart';
import 'semana_tela.dart';
import 'treino_tela.dart';
import 'trilhas_tela.dart';
import 'ultrax_tela.dart';
import 'video_tela.dart';

/// O módulo Exercícios inteiro: quatro abas e as telas de dentro.
class ExerciciosScreen extends ConsumerStatefulWidget {
  const ExerciciosScreen({super.key});
  @override
  ConsumerState<ExerciciosScreen> createState() => _ExerciciosScreenState();
}

class _ExerciciosScreenState extends ConsumerState<ExerciciosScreen> {
  final _treino = GlobalKey<TreinoGuiadoState>();
  static const _abas = {TelaTreino.hoje, TelaTreino.semana, TelaTreino.trilhas, TelaTreino.mim};

  /// Para onde o botão de voltar do celular leva; null = sai do módulo.
  TelaTreino? _antes(TelaTreino t, {required bool conversou}) => switch (t) {
        TelaTreino.hoje || TelaTreino.entrada => null,
        TelaTreino.pergunta => conversou ? TelaTreino.mim : TelaTreino.entrada,
        TelaTreino.entendi => TelaTreino.pergunta,
        TelaTreino.descobre || TelaTreino.comeco => conversou ? TelaTreino.mim : TelaTreino.entendi,
        TelaTreino.teste => TelaTreino.descobre,
        TelaTreino.mapa => conversou ? TelaTreino.evolucao : TelaTreino.comeco,
        TelaTreino.video => TelaTreino.aulas,
        TelaTreino.evolucao => TelaTreino.semana,
        TelaTreino.retrato => TelaTreino.evolucao,
        TelaTreino.ultrax => ref.read(aulaUltraxProvider)?.volta ?? TelaTreino.hoje,
        _ => TelaTreino.hoje,
      };

  void _voltar(TelaTreino t, TelaTreino? antes) {
    final p = ref.read(perguntaTreinoProvider);
    if (t == TelaTreino.treino) {
      _treino.currentState?.sair();
    } else if (t == TelaTreino.pergunta && !p.so && p.n > 0) {
      ref.read(perguntaTreinoProvider.notifier).state = (n: p.n - 1, so: false);
    } else if (antes != null) {
      ref.irTreino(antes);
    }
  }

  @override
  Widget build(BuildContext context) {
    final m = ref.watch(meuTreinoProvider), aulas = ref.watch(aulasProvider).valueOrNull;
    final andamento = ref.watch(andamentoProvider), s = ref.watch(sugestaoProvider), rascunho = ref.watch(rascunhoRetratoProvider);
    final ultrax = ref.watch(aulaUltraxProvider), aula = aulas?[ultrax?.mov], p = ref.watch(perguntaTreinoProvider);
    var t = ref.watch(telaTreinoProvider);
    if (m == null) return Scaffold(backgroundColor: CorCuidar.neutro, body: SafeArea(child: _Abrindo(falhou: ref.watch(cuidarProvider).hasError)));
    final conversou = m.perfil.conversou;
    if (t == TelaTreino.treino && andamento == null) t = TelaTreino.hoje;
    if (t == TelaTreino.video && s?.aula == null) t = TelaTreino.aulas;
    if (t == TelaTreino.ultrax && aula == null) t = TelaTreino.trilhas;
    if (t == TelaTreino.retrato && rascunho == null) t = TelaTreino.evolucao;
    if (!conversou && (_abas.contains(t) || t == TelaTreino.aulas || t == TelaTreino.evolucao)) t = TelaTreino.entrada;
    final antes = _antes(t, conversou: conversou), guiada = t == TelaTreino.treino || t == TelaTreino.ultrax;

    return PopScope(
      canPop: antes == null,
      onPopInvokedWithResult: (saiu, _) {
        if (!saiu) _voltar(t, antes);
      },
      child: Scaffold(
        backgroundColor: CorCuidar.neutro,
        body: SafeArea(
          bottom: false,
          child: SingleChildScrollView(
            // Muda de tela, volta ao topo. No treino, a tela é uma só do começo ao fim.
            key: guiada ? ValueKey(t) : ValueKey((t, t == TelaTreino.pergunta ? p : 0, ref.watch(momentoHojeProvider), ref.watch(abaEvolucaoProvider))),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: switch (t) {
                  TelaTreino.hoje => HojeTreino(m),
                  TelaTreino.semana => SemanaTreino(m),
                  TelaTreino.trilhas => TrilhasTreino(m),
                  TelaTreino.mim => SobreMim(m),
                  TelaTreino.entrada => const EntradaTreino(),
                  TelaTreino.pergunta => PerguntaDaEntrevista(m, key: ValueKey(p), n: p.n, so: p.so),
                  TelaTreino.entendi => EntendiTreino(m),
                  TelaTreino.descobre => DescobreCorpo(m),
                  TelaTreino.teste => TesteCorpo(m),
                  TelaTreino.mapa => MapaDoCorpo(m),
                  TelaTreino.comeco => ComecoTreino(m),
                  TelaTreino.treino => TreinoGuiado(m, andamento!, key: _treino),
                  TelaTreino.aulas => AulasEmVideo(m),
                  TelaTreino.video => AulaYoutube(m, s!),
                  TelaTreino.ultrax => AulaDoUltrax(m, aula!, ultrax!.volta, key: ValueKey(ultrax.mov)),
                  TelaTreino.evolucao => EvolucaoTela(m),
                  TelaTreino.retrato => RetratoDoMes(m, rascunho!),
                },
              ),
            ),
          ),
        ),
        bottomNavigationBar: conversou && (_abas.contains(t) || t == TelaTreino.aulas || t == TelaTreino.evolucao) ? const BarraTreino() : null,
      ),
    );
  }
}

class _Abrindo extends ConsumerWidget {
  const _Abrindo({required this.falhou});
  final bool falhou;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Center(
        child: !falhou
            ? const CircularProgressIndicator()
            : Padding(
                padding: const EdgeInsets.all(24),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text('Não consegui abrir seus exercícios agora. Confira a internet.', textAlign: TextAlign.center, style: NBText.corpo),
                  BotaoLargo('Tentar de novo', tipo: TipoBotao.principal, onTap: () => ref.invalidate(cuidarProvider)),
                  BotaoLargo('Voltar', onTap: () => Navigator.of(context).maybePop()),
                ]),
              ),
      );
}
