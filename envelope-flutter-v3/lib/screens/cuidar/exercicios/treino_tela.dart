import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/cuidar/exercicio/andamento.dart';
import '../../../core/cuidar/exercicio/guia.dart';
import '../../../core/cuidar/exercicio/montar_treino.dart';
import '../../../core/providers/treino_provider.dart';
import '../../../core/services/midia_treino.dart';
import '../../../ui/theme/nb_theme.dart';
import '../../sheets/comum.dart' show avisar;
import '../pecas/folha.dart';
import '../pecas/linhas.dart';
import '../pecas/pecas.dart';
import 'acoes_treino.dart';
import 'dor_treino.dart';
import 'folhas_treino.dart';
import 'passos_treino.dart';
import 'pecas_treino.dart';

/// O treino guiado: um passo por tela, com tempo, contagem, voz e vídeo.
class TreinoGuiado extends ConsumerStatefulWidget {
  const TreinoGuiado(this.m, this.andamento, {super.key});
  final MeuTreino m;
  final Andamento andamento;

  @override
  ConsumerState<TreinoGuiado> createState() => TreinoGuiadoState();
}

class TreinoGuiadoState extends ConsumerState<TreinoGuiado> with WidgetsBindingObserver {
  late final GuiaTreino g = GuiaTreino(
    widget.andamento, ref.read(midiaTreinoProvider),
    voz: widget.m.voz, musica: widget.m.musica,
    aoTerminar: () {
      if (widget.andamento.sugestao.pratica == 'pausa') avisar('Pausa feita. Seu corpo agradece.');
      ref.guardarFeito(widget.m, widget.andamento);
    },
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  /// Saiu do app no meio: o treino espera.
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

  /// O tempo espera enquanto a folha está aberta.
  Future<T?> _parado<T>(Future<T?> Function() folha) async {
    g.segurar(true);
    final r = await folha();
    if (mounted) g.segurar(false);
    return r;
  }

  Future<void> sair() async {
    final sim = await _parado(() => abrirFolha<bool>(context, 'Encerrar por hoje?', (c, _) => [
          Text('O que você já fez fica guardado e conta.', style: NBText.corpo),
          BotaoLargo('Continuar treinando', tipo: TipoBotao.principal, onTap: () => Navigator.pop(c)),
          BotaoLargo('Guardar e encerrar', onTap: () => Navigator.pop(c, true)),
        ]));
    if (sim == true && mounted) g.encerrar();
  }

  Future<void> _mal() async {
    if (await _parado(() => folhaPassandoMal(context)) == true && mounted) g.encerrar();
  }

  Future<void> _dor() async {
    g.segurar(true);
    await sentiuDor(context, ref, widget.m, g);
    if (mounted) g.segurar(false);
  }

  void _trocar() {
    if (g.trocar() == null) avisar('Não achei outro movimento seguro para agora.');
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: g,
        builder: (context, _) {
          final a = widget.andamento;
          if (a.acabou) return const SizedBox.shrink();
          final p = a.atual;
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            TopoGuiado(
              sair: 'Encerrar', onSair: sair, meio: '${a.pos + 1} de ${a.passos.length}', parte: a.pos / a.passos.length, voz: g.voz, musica: g.musica,
              onVoz: () {
                g.mudarVoz();
                ref.mudarTreino({'voz': g.voz});
              },
              onMusica: () {
                g.mudarMusica();
                ref.mudarTreino({'musica': g.musica});
              },
            ),
            ...switch (p.tipo) {
              TipoPasso.ar => [PassoAr(g), BotaoDor('Estou passando mal', onTap: _mal)],
              TipoPasso.descanso => [PassoDescanso(g)],
              TipoPasso.movimento => [PassoMovimento(g, onTrocar: _trocar), BotaoDor('Senti dor', onTap: _dor)],
            },
          ]);
        },
      );
}

/// Encerrar, onde está, voz e música.
class TopoGuiado extends StatelessWidget {
  const TopoGuiado({
    super.key, required this.sair, required this.onSair, required this.meio, required this.parte,
    required this.voz, required this.musica, required this.onVoz, required this.onMusica,
  });
  final String sair, meio;
  final double parte;
  final bool voz, musica;
  final VoidCallback onSair, onVoz, onMusica;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          TextButton(onPressed: onSair, child: Text(sair)),
          Expanded(child: Text(meio, textAlign: TextAlign.end, style: apoio)),
        ]),
        BarraProgresso(parte, NBColors.verde),
        Wrap(alignment: WrapAlignment.center, children: [
          TextButton(onPressed: onVoz, child: Text(voz ? 'Voz ligada' : 'Voz desligada')),
          TextButton(onPressed: onMusica, child: Text(musica ? 'Música ligada' : 'Música desligada')),
        ]),
      ]);
}
