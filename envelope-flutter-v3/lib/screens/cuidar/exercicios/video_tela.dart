import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/cuidar/exercicio/aulas_video.dart';
import '../../../core/cuidar/exercicio/escolha_treino.dart';
import '../../../core/providers/treino_provider.dart';
import '../../../core/services/midia_treino.dart';
import '../../../ui/theme/nb_theme.dart';
import '../pecas/folha.dart';
import '../pecas/linhas.dart';
import '../pecas/pecas.dart';
import 'acoes_treino.dart';
import 'folhas_treino.dart';
import 'navegacao.dart';
import 'pecas_treino.dart';

/// A aula do YouTube dentro do app, no player oficial.
class AulaYoutube extends ConsumerStatefulWidget {
  const AulaYoutube(this.m, this.s, {super.key});
  final MeuTreino m;
  final Sugestao s;

  @override
  ConsumerState<AulaYoutube> createState() => _AulaYoutubeState();
}

class _AulaYoutubeState extends ConsumerState<AulaYoutube> {
  late final AulaVideo a = aulasVideo.firstWhere((x) => x.id == widget.s.aula!.id);
  late final MidiaTreino _midia = ref.read(midiaTreinoProvider);
  final _abriu = DateTime.now();
  String _gosto = '';

  @override
  void initState() {
    super.initState();
    _midia.telaAcesa(true);
  }

  @override
  void dispose() {
    _midia.telaAcesa(false);
    super.dispose();
  }

  void _fim(bool parou) {
    final passou = DateTime.now().difference(_abriu).inMinutes;
    if (parou && passou < 1) return ref.irTreino(TelaTreino.aulas);
    ref.guardarAula(widget.m, widget.s, minutos: parou ? passou.clamp(1, a.minutos) : a.minutos, parou: parou, gosto: _gosto);
  }

  Future<void> _dor() async {
    final para = await abrirFolha<bool>(context, 'Pause o vídeo', (c, _) => [
          Text('Saia da postura devagar e descanse. Se passar, volte só na próxima.', style: NBText.corpo),
          const SizedBox(height: 6),
          Text('Dor no peito, falta de ar forte ou tontura: ligue 192.', style: forte),
          BotaoLargo('Ligar 192', onTap: () => ligar('192')),
          BotaoLargo('Parar por hoje', tipo: TipoBotao.principal, onTap: () => Navigator.pop(c, true)),
          BotaoLargo('Já passou, continuar', onTap: () => Navigator.pop(c)),
        ]);
    if (para == true && mounted) _fim(true);
  }

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        TituloTreino(a.titulo, onVoltar: () => ref.irTreino(TelaTreino.aulas)),
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: AspectRatio(
            aspectRatio: 16 / 9,
            child: ColoredBox(
              color: Colors.black,
              child: !kIsWeb && defaultTargetPlatform == TargetPlatform.android
                  ? AndroidView(viewType: 'com.nossabolso/aula', creationParams: a.id, creationParamsCodec: const StandardMessageCodec())
                  : const SizedBox.expand(),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text('${a.professora}, no YouTube. ${a.minutos} min. Pode ter anúncio.', style: apoio),
        TextButton(onPressed: () => abrirEndereco('https://www.youtube.com/watch?v=${a.id}'), child: const Text('Abrir no YouTube')),
        if (a.nota != null) Text(a.nota!, style: NBText.corpo),
        Text('Se alguma postura incomodar, descanse e volte na próxima.', style: NBText.corpo),
        const SizedBox(height: 12),
        Text('Está sendo bom?', textAlign: TextAlign.center, style: forte),
        Escolhas(const {'bom': 'Gostoso', 'ok': 'Tanto faz', 'ruim': 'Ruim'}, marcada: _gosto, onTap: (v) => setState(() => _gosto = v)),
        ParBotoes(BotaoLargo('Parei antes', onTap: () => _fim(true)), BotaoLargo('Terminei', tipo: TipoBotao.principal, onTap: () => _fim(false))),
        BotaoDor('Senti dor', onTap: _dor),
      ]);
}
