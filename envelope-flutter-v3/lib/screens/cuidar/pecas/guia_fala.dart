import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/ajudas_provider.dart';
import '../../../core/services/voz_raposa.dart';
import '../../../ui/theme/nb_theme.dart';
import '../../../ui/unicorn/unicorn.dart';
import '../../sheets/comum.dart' show avisar;
import 'icone.dart';
import 'paleta.dart';
import 'pecas.dart';

/// Um personagem guia a tela: diz o que fazer, lê em voz alta e explica de
/// outro jeito. Quem fala em cada lugar é sempre o mesmo.
class GuiaFala extends ConsumerStatefulWidget {
  const GuiaFala(this.quem, this.texto, {super.key, this.mais = '', this.humor = UnicornMood.wave});
  final UnicornType quem;
  final String texto, mais;
  final UnicornMood humor;

  @override
  ConsumerState<GuiaFala> createState() => _GuiaFalaState();
}

class _GuiaFalaState extends ConsumerState<GuiaFala> {
  late final VozRaposa _voz = ref.read(vozRaposaProvider);
  var _explica = false;
  String get _dito => _explica && widget.mais.isNotEmpty ? widget.mais : widget.texto;

  @override
  void initState() {
    super.initState();
    _voz;
  }

  @override
  void didUpdateWidget(GuiaFala antigo) {
    super.didUpdateWidget(antigo);
    if (antigo.texto != widget.texto) _explica = false;
  }

  @override
  void dispose() {
    _voz.calar();
    super.dispose();
  }

  Future<void> _ouvir() async {
    if (!await _voz.dizer(_dito) && mounted) avisar('Este celular não conseguiu falar. O texto continua na tela.');
  }

  @override
  Widget build(BuildContext context) {
    final voz = ref.watch(ajudasProvider.select((a) => a.voz));
    return Semantics(
      container: true,
      liveRegion: true,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        FalaCuidar(widget.quem, widget.humor, _dito),
        if (voz || widget.mais.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Wrap(alignment: WrapAlignment.center, spacing: 8, runSpacing: 4, children: [
              if (voz) PilulaFala('Ouvir', icone: 'som', onTap: _ouvir),
              if (widget.mais.isNotEmpty)
                PilulaFala(_explica ? 'Voltar ao resumo' : 'Explicar melhor', onTap: () {
                  _voz.calar();
                  setState(() => _explica = !_explica);
                }),
            ]),
          ),
      ]),
    );
  }
}

class PilulaFala extends StatelessWidget {
  const PilulaFala(this.texto, {super.key, this.icone, required this.onTap});
  final String texto;
  final String? icone;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
            minimumSize: const Size(48, 48), padding: const EdgeInsets.symmetric(horizontal: 16), backgroundColor: NBColors.cartao, foregroundColor: Paleta.de(context).forte, side: BorderSide(color: Paleta.de(context).linha, width: 1.5), shape: const StadiumBorder()),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icone != null) ...[Icone(icone!, tamanho: 20, cor: Paleta.de(context).forte), const SizedBox(width: 8)],
          Flexible(child: Text(texto)),
        ]),
      );
}
