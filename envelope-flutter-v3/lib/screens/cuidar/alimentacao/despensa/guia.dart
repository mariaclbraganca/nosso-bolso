import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/providers/ajuda_provider.dart';
import '../../../../core/providers/comida_provider.dart';
import '../../../../core/services/voz_raposa.dart';
import '../../../../ui/theme/nb_theme.dart';
import '../../../../ui/unicorn/unicorn.dart';
import '../../../sheets/comum.dart' show avisar;
import '../../pecas/icone.dart';
import '../../pecas/linhas.dart';
import '../../pecas/pecas.dart';
import '../navegacao.dart';
import 'textos_guia.dart';

/// Título com o voltar da própria tela.
class TopoDespensa extends ConsumerWidget {
  const TopoDespensa(this.titulo, {super.key});
  final String titulo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(telaComidaProvider);
    return TopoComida(titulo, para: voltaParaPlano(t, ref.watch(veioDoPlanoProvider)) ?? voltaDaDespensa[t] ?? TelaComida.hoje);
  }
}

/// A raposa guia a tela: diz o que fazer, lê em voz alta e explica de outro jeito.
class GuiaRaposa extends ConsumerStatefulWidget {
  const GuiaRaposa(this.texto, {super.key, this.feliz = false, this.compacta = false});
  final String texto;
  final bool feliz;

  /// Sem o desenho: para telas em que o teclado ocupa metade.
  final bool compacta;

  @override
  ConsumerState<GuiaRaposa> createState() => _GuiaRaposaState();
}

class _GuiaRaposaState extends ConsumerState<GuiaRaposa> {
  late final VozRaposa _voz;
  var _explica = false;

  String get _mais => explicacoes[ref.read(telaComidaProvider)] ?? '';
  String get _dito => _explica && _mais.isNotEmpty ? _mais : widget.texto;

  @override
  void initState() {
    super.initState();
    _voz = ref.read(vozRaposaProvider);
    _sozinha();
  }

  @override
  void didUpdateWidget(GuiaRaposa antigo) {
    super.didUpdateWidget(antigo);
    if (antigo.texto == widget.texto) return;
    _explica = false;
    _sozinha();
  }

  /// Só para quem ligou "Falar em voz alta".
  void _sozinha() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && ref.read(minhaComidaProvider)?.ajuda('voz') == true) _voz.dizer(_dito);
      });

  Future<void> _ouvir() async {
    if (!await _voz.dizer(_dito) && mounted && !ref.read(raposaFalandoProvider)) avisar('Este celular não conseguiu falar agora.');
  }

  @override
  void dispose() {
    _voz.calar();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fala = widget.compacta
        ? Padding(padding: const EdgeInsets.only(bottom: 4), child: Text(_dito, style: NBText.corpo))
        : FalaCuidar.raposa(_dito, humor: ref.watch(raposaFalandoProvider) || widget.feliz ? UnicornMood.celebrate : UnicornMood.wave);
    return Semantics(
      liveRegion: true,
      container: true,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        fala,
        Padding(
          padding: EdgeInsets.only(top: widget.compacta ? 0 : 2, bottom: widget.compacta ? 4 : 14),
          child: Wrap(alignment: WrapAlignment.center, spacing: 8, runSpacing: 4, children: [
            _Botao('Ouvir', icone: 'som', onTap: _ouvir),
            if (_mais.isNotEmpty)
              _Botao(_explica ? 'Voltar ao começo' : 'Explicar melhor', onTap: () {
                setState(() => _explica = !_explica);
                _sozinha();
              }),
          ]),
        ),
      ]),
    );
  }
}

class _Botao extends StatelessWidget {
  const _Botao(this.texto, {this.icone, required this.onTap});
  final String texto;
  final String? icone;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
            minimumSize: const Size(48, 48), padding: const EdgeInsets.symmetric(horizontal: 16), backgroundColor: NBColors.cartao, foregroundColor: NBColors.verde, side: const BorderSide(color: NBColors.linha, width: 1.5), shape: const StadiumBorder()),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icone != null) ...[Icone(icone!, tamanho: 20, cor: NBColors.verde), const SizedBox(width: 8)],
          Flexible(child: Text(texto)),
        ]),
      );
}

/// Botão que ocupa a linha toda: o nome da ação e o que acontece.
class BotaoGrande extends StatelessWidget {
  const BotaoGrande(this.titulo, this.texto, {super.key, this.icone, this.principal = false, required this.onTap});
  final String titulo, texto;
  final String? icone;
  final bool principal;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cor = principal ? Colors.white : NBColors.tinta;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Semantics(
        button: true,
        child: Material(
          color: principal ? NBColors.verde : NBColors.cartao,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: principal ? NBColors.verde : NBColors.linha, width: 1.5)),
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 72),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(children: [
                  if (icone != null) ...[Icone(icone!, tamanho: 28, cor: principal ? Colors.white : NBColors.verde), const SizedBox(width: 14)],
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(titulo, style: forte.copyWith(fontSize: 17.5, color: cor)),
                      if (texto.isNotEmpty) Text(texto, style: apoio.copyWith(color: principal ? Colors.white : null)),
                    ]),
                  ),
                  if (icone == null) const Icone('vai', cor: NBColors.tintaSuave),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
