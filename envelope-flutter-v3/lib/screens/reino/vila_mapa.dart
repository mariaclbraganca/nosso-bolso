import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/reino/cena.dart';
import '../../core/reino/ficha.dart';
import '../../core/reino/mapa.dart';
import '../../ui/unicorn/boneco_visivel.dart';
import 'vila_arte.dart';
import 'vila_entrada.dart';
import 'vila_pintor.dart';
import 'vila_placa.dart';

/// Castelos em que a pessoa já entrou desde que abriu o app: a entrada fica curta.
final castelosVisitadosProvider = StateProvider<Set<String>>((ref) => {});

/// Uma entrada está acontecendo: a tela esconde o cabeçalho e o pergaminho.
final entrandoNoCasteloProvider = StateProvider<bool>((ref) => false);

/// O mapa da Vila: castelos, placas e guardiões soltos. Tocar num castelo faz o
/// guardião correr, a porta abrir e o módulo começar. Um toque durante a entrada pula.
class VilaMapa extends ConsumerStatefulWidget {
  const VilaMapa({super.key, required this.arte, required this.periodo, required this.linhas, required this.onAbrir, this.folgaEmbaixo = 0});
  final VilaArte arte;
  final String periodo;
  final Map<String, String> linhas;
  final ValueChanged<Ficha> onAbrir;
  final double folgaEmbaixo;

  @override
  ConsumerState<VilaMapa> createState() => VilaMapaState();
}

class VilaMapaState extends ConsumerState<VilaMapa> with TickerProviderStateMixin, EntradaNoCastelo {
  @override
  final cena = VilaCena();
  @override
  final rolagem = ScrollController();
  final _relogio = ValueNotifier(0);
  late final Ticker _tique = createTicker(_quadro);

  @override
  void initState() {
    super.initState();
    iniciarEntrada();
    _tique.start();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    cena.parado = MediaQuery.disableAnimationsOf(context);
  }

  @override
  void dispose() {
    _tique.dispose();
    encerrarEntrada();
    rolagem.dispose();
    _relogio.dispose();
    super.dispose();
  }

  void _quadro(Duration d) {
    // Com outra tela por cima, ninguém anda: não gasta bateria à toa.
    if (!(ModalRoute.of(context)?.isCurrent ?? true)) return;
    cena.tique(d.inMicroseconds / 1000);
    acompanharCorrida();
    _relogio.value++;
  }

  @override
  Widget build(BuildContext context) {
    final bonecos = BonecoVisivel.de(context), arte = widget.arte.periodo(widget.periodo);
    return LayoutBuilder(builder: (context, caixa) {
      final e = caixa.maxWidth / larguraDoMapa, alt = alturaDoMapa(fichasDoReino.length) * e;
      escala = e;
      arte.prepararChapa(e * MediaQuery.devicePixelRatioOf(context));
      alturaDaTela = caixa.maxHeight;
      return ClipRect(
        child: Stack(fit: StackFit.expand, children: [
          AnimatedBuilder(
            animation: zoom,
            builder: (_, filho) => Transform(transform: matrizDoZoom(), child: filho),
            child: SingleChildScrollView(
              controller: rolagem,
              physics: ocupado == null ? const ClampingScrollPhysics() : const NeverScrollableScrollPhysics(),
              child: SizedBox(
                width: caixa.maxWidth,
                height: alt + widget.folgaEmbaixo,
                child: Stack(children: [
                  Positioned(left: 0, top: 0, width: caixa.maxWidth, height: alt, child: RepaintBoundary(child: CustomPaint(painter: VilaPintor(arte, cena, abriuEm, _relogio, dePerto: () => ocupado != null)))),
                  for (var i = 0; i < fichasDoReino.length; i++) PlacaDoCastelo(fichasDoReino[i], lugar(i), e, widget.linhas[fichasDoReino[i].id] ?? '', onTap: () => entrar(fichasDoReino[i])),
                  if (bonecos) Positioned(left: 0, top: 0, width: caixa.maxWidth, height: alt, child: IgnorePointer(child: RepaintBoundary(child: CustomPaint(painter: GuardioesPintor(widget.arte, cena, _relogio))))),
                ]),
              ),
            ),
          ),
          if (dentro != null) SalaoDeDentro(widget.arte, dentro!, corredor, bonecos: bonecos),
          IgnorePointer(child: AnimatedOpacity(opacity: luz == null ? 0 : 1, duration: const Duration(milliseconds: 200), child: ColoredBox(color: luz ?? ultimaLuz))),
          // Durante a entrada, qualquer toque pula direto para o módulo.
          if (ocupado != null) Positioned.fill(child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: () => abrir(ocupado!))),
        ]),
      );
    });
  }
}
