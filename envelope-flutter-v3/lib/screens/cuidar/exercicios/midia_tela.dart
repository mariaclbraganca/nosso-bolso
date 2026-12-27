import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/cuidar/exercicio/movimentos.dart';
import '../../../core/services/midia_treino.dart';
import '../../../ui/theme/nb_theme.dart';

/// Movimentos com vídeo nosso.
const videoDoMovimento = {
  'cadeira': 'cadeira', 'agacha': 'agacha', 'parede': 'parede', 'inclina': 'inclina', 'completa': 'completa', 'prancha': 'prancha',
  'ponte': 'ponte', 'inseto': 'inseto', 'perdig': 'perdig', 'superh': 'superh', 'gato': 'gato', 'cachorro': 'cachorroar',
  'crianca': 'criancaar', 'borbol': 'borbolar', 'frente': 'frentear', 'paredep': 'paredepar', 'relaxa': 'relaxa', 'joelho': 'joelho', 'agulha': 'agulha', 'cobra': 'cobra', 'arvore': 'arvore',
};

/// Um clipe. Até abrir, ou se falhar, mostra [reserva].
class VideoTreino extends ConsumerStatefulWidget {
  const VideoTreino(this.nome, {super.key, this.de = 0, this.ate = 1, this.ritmo = 1, this.pausado = false, this.aoPassar, this.aoMudar, this.reserva});
  final String nome;
  final double de, ate, ritmo;
  final bool pausado;
  final VoidCallback? aoPassar;
  final ValueChanged<double>? aoMudar;
  final Widget? reserva;

  @override
  ConsumerState<VideoTreino> createState() => _VideoTreinoState();
}

class _VideoTreinoState extends ConsumerState<VideoTreino> {
  late final MidiaTreino _midia = ref.read(midiaTreinoProvider);
  VideoAberto? _v;
  int _pedido = 0;

  @override
  void initState() {
    super.initState();
    _abrir();
  }

  Future<void> _abrir() async {
    final p = ++_pedido, nome = widget.nome;
    final novo = await _midia.abrirVideo(nome);
    if (!mounted || p != _pedido) return _midia.fecharVideo(novo);
    final velho = _v;
    novo?.aoPassar = () => widget.aoPassar?.call();
    novo?.posicao.addListener(() => widget.aoMudar?.call(novo.posicao.value));
    setState(() => _v = novo);
    _midia.fecharVideo(velho);
    if (novo == null) {
      widget.aoPassar?.call(); // sem vídeo, ninguém fica esperando
    } else {
      _tocar();
    }
  }

  Future<void> _tocar() async {
    final v = _v;
    await v?.tocar(de: widget.de, ate: widget.ate, ritmo: widget.ritmo);
    if (widget.pausado) await v?.pausar();
  }

  @override
  void didUpdateWidget(VideoTreino a) {
    super.didUpdateWidget(a);
    if (a.nome != widget.nome) {
      _abrir();
    } else if (a.de != widget.de || a.ate != widget.ate || a.ritmo != widget.ritmo) {
      _tocar();
    } else if (a.pausado != widget.pausado) {
      widget.pausado ? _v?.pausar() : _v?.continuar();
    }
  }

  @override
  void dispose() {
    _pedido++;
    _midia.fecharVideo(_v);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _v == null ? widget.reserva ?? const SizedBox.expand() : Texture(textureId: _v!.id);
}

/// Moldura branca de vídeo ou figura.
class Moldura extends StatelessWidget {
  const Moldura({super.key, required this.filho, this.proporcao = 16 / 9});
  final Widget filho;
  final double proporcao;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: ColoredBox(color: Colors.white, child: AspectRatio(aspectRatio: proporcao, child: filho)),
      );
}

/// As figuras do movimento, uma por cima da outra; [posicao] escolhe qual aparece.
class FigurasMovimento extends StatelessWidget {
  const FigurasMovimento(this.mov, {super.key, this.posicao = 0});
  final String mov;
  final int posicao;

  @override
  Widget build(BuildContext context) {
    final m = movimentos[mov]!;
    return Semantics(
      image: true,
      label: m.nome,
      child: Stack(fit: StackFit.expand, children: [
        for (final (i, f) in m.figuras.indexed)
          AnimatedOpacity(
            opacity: m.figuras.length < 2 || i == posicao ? 1 : 0,
            duration: const Duration(milliseconds: 450),
            child: Image.asset(figuraDoMovimento(f), fit: BoxFit.contain, errorBuilder: (_, __, ___) => const SizedBox.shrink()),
          ),
      ]),
    );
  }
}

/// Vídeo quando existe; senão, a figura.
class MostraMovimento extends StatelessWidget {
  const MostraMovimento(this.mov, {super.key, this.posicao = 0, this.pausado = false, this.devagar = false});
  final String mov;
  final int posicao;
  final bool pausado, devagar;

  @override
  Widget build(BuildContext context) {
    final f = FigurasMovimento(mov, posicao: posicao), v = videoDoMovimento[mov];
    return Moldura(filho: v == null ? f : VideoTreino(v, pausado: pausado, ritmo: devagar ? .5 : 1, reserva: f));
  }
}

/// Figura pequena das listas.
class Miniatura extends StatelessWidget {
  const Miniatura(this.mov, {super.key, this.ultima = false});
  final String mov;
  final bool ultima;

  @override
  Widget build(BuildContext context) {
    final f = movimentos[mov]!.figuras;
    return Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: NBColors.linha)),
      child: ExcludeSemantics(child: Image.asset(figuraDoMovimento(ultima ? f.last : f.first), fit: BoxFit.contain, errorBuilder: (_, __, ___) => const SizedBox.shrink())),
    );
  }
}
