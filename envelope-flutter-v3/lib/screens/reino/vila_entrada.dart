import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/reino/cena.dart';
import '../../core/reino/ficha.dart';
import '../../core/reino/mapa.dart';
import 'vila_arte.dart';
import 'vila_mapa.dart';
import 'vila_pintor.dart';

/// A entrada no castelo, passo a passo: o guardião corre, a tela chega perto, a
/// porta abre, a luz acende, aparece o salão de dentro e o módulo começa.
mixin EntradaNoCastelo on ConsumerState<VilaMapa>, TickerProvider {
  VilaCena get cena;
  ScrollController get rolagem;

  late final AnimationController zoom, corredor;
  final abriuEm = <String, double>{};
  Ficha? ocupado, dentro;
  Color? luz;
  Color ultimaLuz = Colors.white;
  double escala = 1, alturaDaTela = 0;
  Offset _origem = Offset.zero, _alvo = Offset.zero;
  double _aumento = 1;
  int _vez = 0;
  bool _abrindo = false;

  void iniciarEntrada() {
    zoom = AnimationController(vsync: this, duration: const Duration(milliseconds: 460));
    corredor = AnimationController(vsync: this, duration: const Duration(milliseconds: 1750));
  }

  void encerrarEntrada() {
    _vez++;
    zoom.dispose();
    corredor.dispose();
  }

  /// A tela chega perto da porta: o ponto da porta vai para o meio e cresce.
  Matrix4 matrizDoZoom() {
    final t = Curves.easeIn.transform(zoom.value), s = 1 + (_aumento - 1) * t, em = Offset.lerp(_origem, _alvo, t)!;
    return Matrix4.identity()
      ..translateByDouble(em.dx, em.dy, 0, 1)
      ..scaleByDouble(s, s, 1, 1)
      ..translateByDouble(-_origem.dx, -_origem.dy, 0, 1);
  }

  /// Na entrada-espetáculo, a tela acompanha o guardião pela estrada.
  void acompanharCorrida() {
    final f = ocupado;
    if (f == null || !f.show || !cena.correndo(f.guardiao) || !rolagem.hasClients) return;
    final alvo = ((cena.andantes[f.guardiao]!.y - 330) * escala).clamp(0.0, rolagem.position.maxScrollExtent);
    rolagem.jumpTo(rolagem.offset + (alvo - rolagem.offset) * .14);
  }

  void _acender(Color cor) => setState(() => luz = ultimaLuz = cor);

  Future<void> entrar(Ficha f) async {
    if (ocupado != null) return abrir(ocupado!);
    final curta = !f.show && ref.read(castelosVisitadosProvider).contains(f.id);
    if (cena.parado) return abrir(f);
    final vez = ++_vez;
    setState(() => ocupado = f);
    ref.read(entrandoNoCasteloProvider.notifier).state = true;
    Future<bool> passa(double ms) async {
      await Future<void>.delayed(Duration(milliseconds: ms.round()));
      return mounted && vez == _vez;
    }

    if (!curta) {
      final dur = cena.correrAte(f);
      if (f.show) {
        if (!await passa(dur - 200)) return;
        abriuEm[f.id] = cena.agora;
        if (!await passa(200)) return;
        cena.entrarGirandoAgora(f.guardiao);
        if (!await passa(VilaCena.duracaoDaEntrada)) return;
      } else if (!await passa(dur)) {
        return;
      }
    }
    final p = lugarDaFicha(f.id), ms = curta ? 240.0 : 460.0, largura = larguraDoMapa * escala;
    _origem = Offset(p.x * escala, (p.y - 20 * p.tam) * escala - (rolagem.hasClients ? rolagem.offset : 0));
    _alvo = Offset(largura / 2, alturaDaTela * .52);
    _aumento = (largura * .62) / (30 * p.tam * escala);
    zoom
      ..duration = Duration(milliseconds: ms.round())
      ..forward(from: 0);
    if (!await passa(ms * .55)) return;
    abriuEm.putIfAbsent(f.id, () => cena.agora);
    if (!await passa(ms * .45 + 120)) return;
    _acender(widget.arte.cor(f.id, 'fundo'));
    if (!await passa(210)) return;
    if (curta) return abrir(f);
    // Entrada completa: o salão de dentro, com o guardião correndo até o portal.
    setState(() {
      dentro = f;
      luz = null;
    });
    corredor.forward(from: 0);
    if (!await passa(1750)) return;
    _acender(const Color(0xFFFFF8DC));
    if (!await passa(230)) return;
    abrir(f);
  }

  /// Abre o módulo. A luz fica acesa até a tela nova cobrir tudo; só então a
  /// Vila volta ao normal, pronta para a volta.
  void abrir(Ficha f) {
    if (_abrindo) return;
    _abrindo = true;
    _vez++;
    cena.soltar();
    corredor.stop();
    final entrando = ref.read(entrandoNoCasteloProvider.notifier);
    ref.read(castelosVisitadosProvider.notifier).update((v) => {...v, f.id});
    setState(() {
      ocupado = f;
      luz = ultimaLuz = widget.arte.cor(f.id, 'fundo');
    });
    entrando.state = true;
    widget.onAbrir(f);
    Future<void>.delayed(const Duration(milliseconds: 450), () {
      entrando.state = false;
      if (!mounted) return;
      _abrindo = false;
      zoom.value = 0;
      abriuEm.clear();
      setState(() {
        ocupado = dentro = null;
        luz = null;
      });
    });
  }
}

/// O salão de dentro do castelo, em tela cheia.
class SalaoDeDentro extends StatelessWidget {
  const SalaoDeDentro(this.arte, this.ficha, this.anda, {super.key, required this.bonecos});
  final VilaArte arte;
  final Ficha ficha;
  final Animation<double> anda;
  final bool bonecos;

  @override
  Widget build(BuildContext context) => Stack(fit: StackFit.expand, children: [
        CustomPaint(painter: InteriorPintor(arte, ficha, anda, bonecos: bonecos)),
        Positioned(
          left: 16,
          right: 16,
          bottom: 22,
          child: Text(
            '${guardioes[ficha.guardiao]!.nome} leva você para ${ficha.nome}',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w800, shadows: [Shadow(blurRadius: 8, color: Color(0xAA000000), offset: Offset(0, 2))]),
          ),
        ),
      ]);
}
