part of 'nb_components.dart';

/// Controle segmentado no trilho afundado. Com [porLinha], quebra em fileiras.
class Segmentado<T> extends StatelessWidget {
  const Segmentado({super.key, required this.opcoes, required this.valor, required this.onChanged, this.porLinha});
  final int? porLinha;
  final Map<T, String> opcoes;
  final T valor;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final todas = opcoes.entries.toList(), n = porLinha ?? todas.length;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: NBColors.afundado, borderRadius: BorderRadius.circular(NBRadius.campo)),
      child: Column(children: [
        for (var i = 0; i < todas.length; i += n) SizedBox(height: n < todas.length ? 40 : 36, child: _fileira(todas.skip(i).take(n))),
      ]),
    );
  }

  Widget _fileira(Iterable<MapEntry<T, String>> opcoes) => Row(
        children: [
          for (final o in opcoes)
            Expanded(
              child: GestureDetector(
                onTap: () => onChanged(o.key),
                behavior: HitTestBehavior.opaque,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: o.key == valor ? NBColors.cartao : Colors.transparent,
                    borderRadius: BorderRadius.circular(9),
                    border: o.key == valor ? Border.all(color: NBColors.linha) : null,
                  ),
                  // Com letra grande, diminui em vez de cortar o nome.
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      o.value,
                      style: NBText.rotulo.copyWith(fontSize: 14, color: o.key == valor ? NBColors.tinta : NBColors.tintaSuave),
                    ),
                  ),
                ),
              ),
            ),
        ],
      );
}

/// Chip selecionável (pílula).
class ChipNB extends StatelessWidget {
  const ChipNB({super.key, required this.rotulo, required this.selecionado, required this.onTap, this.icone});
  final String rotulo;
  final bool selecionado;
  final VoidCallback onTap;
  final Widget? icone;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selecionado ? NBColors.tinta : NBColors.cartao,
      shape: StadiumBorder(side: BorderSide(color: selecionado ? NBColors.tinta : NBColors.linha, width: 1.5)),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 40),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icone != null) ...[icone!, const SizedBox(width: 6)],
                Flexible(child: Text(rotulo, style: NBText.rotulo.copyWith(fontSize: 14, color: selecionado ? NBColors.papel : NBColors.tinta))),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Selo pequeno (ex.: "NFC-e", "automático", "lido pela IA").
class SeloNB extends StatelessWidget {
  const SeloNB(this.texto, {super.key, this.cor = NBColors.tintaSuave, this.fundo = NBColors.afundado, this.ia = false});
  final String texto;
  final Color cor;
  final Color fundo;
  final bool ia;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(color: fundo, borderRadius: BorderRadius.circular(6)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (ia) ...[const EstrelaIA(tamanho: 11, cor: NBColors.ambarTexto), const SizedBox(width: 3)],
          Flexible(child: Text(texto, style: NBText.legenda.copyWith(fontSize: 11, fontWeight: FontWeight.w700, color: cor))),
        ],
      ),
    );
  }
}

/// Campo de valor grande, em reais, com máscara.
class CampoValor extends StatelessWidget {
  const CampoValor({
    super.key,
    required this.controller,
    this.rotulo = 'Valor',
    this.prefixo = 'R\$',
    this.corValor = NBColors.tinta,
    this.autofocus = false,
    this.onChanged,
  });

  final TextEditingController controller;
  final String rotulo;
  final String prefixo;
  final Color corValor;
  final bool autofocus;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(rotulo, style: NBText.rotulo.copyWith(color: NBColors.tintaSuave)),
        const SizedBox(height: 6),
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(prefixo, style: NBText.valorCartao.copyWith(color: NBColors.tintaSuave)),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: controller,
                autofocus: autofocus,
                onChanged: onChanged,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [ReaisInputFormatter()],
                style: NBText.saldo.copyWith(fontSize: 40, color: corValor),
                decoration: InputDecoration(
                  hintText: '0,00',
                  hintStyle: NBText.saldo.copyWith(fontSize: 40, color: NBColors.linha),
                  filled: false,
                  isDense: true,
                  contentPadding: EdgeInsets.zero,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        const Divider(),
      ],
    );
  }
}
