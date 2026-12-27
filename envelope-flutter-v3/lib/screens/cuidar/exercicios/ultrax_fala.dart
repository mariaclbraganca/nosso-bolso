import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/ajudas_provider.dart';
import '../../../core/services/midia_treino.dart';
import '../../../ui/theme/nb_theme.dart';
import '../pecas/linhas.dart';
import 'ultrax.dart';

/// O Ultrax com o balão da fala.
class BalaoUltrax extends StatelessWidget {
  const BalaoUltrax(this.texto, {super.key, this.falando = false, this.calmo = false, this.desenho = true, this.fim});
  final String texto;
  final bool falando, calmo, desenho;
  final Widget? fim;

  @override
  Widget build(BuildContext context) => Row(children: [
        if (desenho) ...[Ultrax(falando: falando, calmo: calmo), const SizedBox(width: 10)],
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: NBColors.cartao, borderRadius: BorderRadius.circular(16)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Ultrax', style: forte.copyWith(color: NBColors.reserva)),
              Semantics(liveRegion: true, child: Text(texto, style: NBText.corpo)),
              if (fim != null) fim!,
            ]),
          ),
        ),
      ]);
}

/// Fora das aulas ele só fala alto quando a pessoa pede, ou quando [sozinho].
class FalaUltrax extends ConsumerStatefulWidget {
  const FalaUltrax(this.texto, {super.key, this.sozinho = false});
  final String texto;
  final bool sozinho;

  @override
  ConsumerState<FalaUltrax> createState() => _FalaUltraxState();
}

class _FalaUltraxState extends ConsumerState<FalaUltrax> {
  late final MidiaTreino _midia = ref.read(midiaTreinoProvider);
  var _falando = false;

  @override
  void initState() {
    super.initState();
    _midia;
    if (widget.sozinho) WidgetsBinding.instance.addPostFrameCallback((_) => _dizer());
  }

  @override
  void didUpdateWidget(FalaUltrax a) {
    super.didUpdateWidget(a);
    if (widget.sozinho && a.texto != widget.texto) WidgetsBinding.instance.addPostFrameCallback((_) => _dizer());
  }

  Future<void> _dizer() async {
    if (!mounted) return;
    setState(() => _falando = true);
    final dito = widget.texto;
    await _midia.dizer([dito]);
    if (mounted && dito == widget.texto) setState(() => _falando = false);
  }

  @override
  void dispose() {
    _midia.calar();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final a = ref.watch(ajudasProvider);
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: BalaoUltrax(widget.texto,
          falando: _falando,
          desenho: a.boneco,
          fim: a.voz ? TextButton.icon(onPressed: _dizer, icon: const Icon(Icons.volume_up_rounded, size: 20), label: const Text('Ouvir')) : null),
    );
  }
}
