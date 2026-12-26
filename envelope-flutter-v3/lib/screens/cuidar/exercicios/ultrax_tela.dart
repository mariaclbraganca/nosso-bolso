import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/cuidar/exercicio/aula.dart';
import '../../../core/cuidar/exercicio/guia_aula.dart';
import '../../../core/providers/treino_provider.dart';
import '../../../core/services/midia_treino.dart';
import '../../../ui/theme/nb_theme.dart';
import '../pecas/folha.dart';
import '../pecas/linhas.dart';
import '../pecas/pecas.dart';
import 'acoes_treino.dart';
import 'cena_aula.dart';
import 'folhas_treino.dart';
import 'navegacao.dart';
import 'pecas_treino.dart';
import 'treino_tela.dart' show TopoGuiado;
import 'ultrax.dart';

/// A aula de um movimento, com o Ultrax falando e mostrando.
class AulaDoUltrax extends ConsumerStatefulWidget {
  const AulaDoUltrax(this.m, this.aula, this.volta, {super.key});
  final MeuTreino m;
  final Aula aula;
  final TelaTreino volta;

  @override
  ConsumerState<AulaDoUltrax> createState() => _AulaDoUltraxState();
}

class _AulaDoUltraxState extends ConsumerState<AulaDoUltrax> with WidgetsBindingObserver {
  late final g = GuiaAula(widget.aula, ref.read(midiaTreinoProvider), voz: widget.m.voz, musica: widget.m.musica);
  bool _respondeu = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.paused && !g.pausado) g.pausar();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    g.dispose();
    super.dispose();
  }

  void _fechar() => ref.irTreino(widget.volta);

  void _ir(int n) {
    setState(() => _respondeu = false);
    g.ir(n);
  }

  void _foi(bool bem) {
    setState(() => _respondeu = true);
    ref.mudarTreino({'sabe': {...?(widget.m.perfil.dados['sabe'] as Map?)?.cast<String, dynamic>(), widget.aula.mov: bem ? 'facil' : 'dificil'}});
    g.responder(bem);
  }

  Future<void> _dor() async {
    g.calar();
    await abrirFolha<void>(context, 'Pare agora', (c, _) => [
          Text('Saia da posição devagar e descanse. Dor não faz parte do exercício.', style: NBText.corpo),
          const SizedBox(height: 6),
          Text('Dor no peito, falta de ar forte ou tontura: ligue 192.', style: forte),
          BotaoLargo('Ligar 192', onTap: () => ligar('192')),
          BotaoLargo('Fechar a aula', tipo: TipoBotao.principal, onTap: () => Navigator.pop(c)),
        ]);
    if (mounted) _fechar();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: g,
        builder: (context, _) {
          final n = g.parte;
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            TopoGuiado(
              sair: 'Fechar', onSair: _fechar, meio: n < 0 ? 'Aula' : g.fim ? 'Fim' : '${n + 1} de ${g.total}', parte: (n + 1) / g.total, voz: g.voz, musica: g.musica,
              onVoz: () {
                g.mudarVoz();
                ref.mudarTreino({'voz': g.voz});
              },
              onMusica: () {
                g.mudarMusica();
                ref.mudarTreino({'musica': g.musica});
              },
            ),
            TituloTreino(g.titulo, meio: true),
            if (!g.fim) CenaDaAula(g, abertura: n < 0),
            const SizedBox(height: 10),
            _Fala(g),
            if (n < 0)
              BotaoLargo('Começar a aula', tipo: TipoBotao.principal, onTap: () => _ir(0))
            else if (g.fim) ...[
              if (_respondeu)
                BotaoLargo('Voltar', tipo: TipoBotao.principal, onTap: _fechar)
              else
                ParBotoes(BotaoLargo('Consegui bem', onTap: () => _foi(true)), BotaoLargo('Foi difícil', onTap: () => _foi(false))),
              BotaoLargo('Ver de novo', onTap: () => _ir(0)),
              BotaoDor('Senti dor', onTap: _dor),
            ] else ...[
              ParBotoes(BotaoLargo(g.pausado ? 'Continuar' : 'Pausar', onTap: g.pausar), BotaoLargo(g.tentando ? 'Terminei' : 'Próxima parte', tipo: TipoBotao.principal, onTap: () => _ir(n + 1))),
              BotaoLargo('Repetir esta parte', onTap: () => _ir(n)),
              BotaoDor('Senti dor', onTap: _dor),
            ],
          ]);
        },
      );
}

class _Fala extends StatelessWidget {
  const _Fala(this.g);
  final GuiaAula g;

  @override
  Widget build(BuildContext context) => Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
        Ultrax(falando: g.falando && !g.pausado, calmo: g.aula.calma && g.parte >= 0 && !g.fim),
        const SizedBox(width: 10),
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: NBColors.cartao, borderRadius: BorderRadius.circular(16)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Ultrax', style: forte.copyWith(color: NBColors.reserva)),
              Semantics(liveRegion: true, child: Text(g.legenda, style: NBText.corpo)),
            ]),
          ),
        ),
      ]);
}
