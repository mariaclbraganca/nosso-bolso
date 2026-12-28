import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/treino_provider.dart';
import '../../../core/services/aparelho_cuidar.dart';
import '../../../ui/theme/nb_theme.dart';
import '../../sheets/comum.dart' show avisar;
import '../pecas/linhas.dart';
import '../pecas/pecas.dart';
import 'mim_tela.dart' show fotosEvolucaoProvider;

/// Fotos da evolução: só neste celular, escondidas até a pessoa abrir com a
/// senha do aparelho.
class FotosDaEvolucao extends ConsumerStatefulWidget {
  const FotosDaEvolucao(this.m, {super.key});
  final MeuTreino m;

  @override
  ConsumerState<FotosDaEvolucao> createState() => _FotosDaEvolucaoState();
}

class _FotosDaEvolucaoState extends ConsumerState<FotosDaEvolucao> with WidgetsBindingObserver {
  bool _abertas = false;
  double _corte = .5;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  /// Saiu do app: as fotos voltam a ficar escondidas.
  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.paused && _abertas) setState(() => _abertas = false);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _tirar() async {
    final ap = ref.read(aparelhoProvider);
    try {
      final f = await ap.fotografar();
      if (f == null) return;
      await ap.guardarEvolucao(f.path, widget.m.numeroSemana);
      if (mounted) ref.invalidate(fotosEvolucaoProvider);
    } catch (_) {
      avisar('Não consegui guardar a foto. Tente de novo.', erro: true);
    }
  }

  Future<void> _ver() async {
    if (_abertas) return setState(() => _abertas = false);
    try {
      if (await ref.read(aparelhoProvider).desbloquear() && mounted) setState(() => _abertas = true);
    } catch (_) {
      avisar('Não consegui pedir a senha do celular.', erro: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (kIsWeb) return Text('As fotos da evolução ficam só no celular. Abra o app por lá.', style: NBText.corpo);
    final l = ref.watch(fotosEvolucaoProvider).valueOrNull ?? const <String>[];
    return CartaoCuidar(titulo: 'Suas fotos', filhos: [
      if (l.isEmpty)
        Text('Roupa de treino, mesmo lugar, mesma luz, celular apoiado a dois metros.', style: NBText.corpo)
      else if (!_abertas) ...[
        Text(l.length == 1 ? 'Foto do começo guardada. A comparação aparece com a próxima.' : '${l.length} fotos guardadas, escondidas até você tocar.', style: NBText.corpo),
        BotaoLargo(l.length == 1 ? 'Ver a foto' : 'Comparar começo e agora', onTap: _ver),
      ] else ...[
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: AspectRatio(
            aspectRatio: 3 / 4,
            child: Stack(fit: StackFit.expand, children: [
              Image.file(File(l.first), fit: BoxFit.cover, semanticLabel: 'Foto do começo'),
              if (l.length > 1) ClipRect(clipper: _Direita(_corte), child: Image.file(File(l.last), fit: BoxFit.cover, semanticLabel: 'Foto mais recente')),
            ]),
          ),
        ),
        if (l.length > 1) ...[
          Slider(value: _corte, onChanged: (v) => setState(() => _corte = v), semanticFormatterCallback: (v) => 'Comparar: ${(v * 100).round()} por cento'),
          Text('Começo à esquerda, agora à direita', textAlign: TextAlign.center, style: apoio),
        ],
        BotaoLargo('Esconder', onTap: _ver),
      ],
      BotaoLargo(l.isEmpty ? 'Tirar a primeira foto' : 'Foto de agora', onTap: _tirar),
      const SizedBox(height: 6),
      Text(
        'Ficam só neste celular, atrás da senha dele. Não vão para a internet, para a família nem para a inteligência artificial. Se trocar de celular, elas não vão junto.',
        style: apoio,
      ),
    ]);
  }
}

class _Direita extends CustomClipper<Rect> {
  _Direita(this.corte);
  final double corte;
  @override
  Rect getClip(Size s) => Rect.fromLTRB(s.width * corte, 0, s.width, s.height);
  @override
  bool shouldReclip(_Direita o) => o.corte != corte;
}
