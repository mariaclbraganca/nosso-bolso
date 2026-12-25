import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/utils/moeda.dart';
import '../../../ui/theme/nb_theme.dart';

class CampoCusto extends StatelessWidget {
  const CampoCusto({super.key, required this.controller, required this.rotulo, this.reais = false, this.inteiro = false, this.ajuda});
  final TextEditingController controller;
  final String rotulo;
  final bool reais;
  final bool inteiro;
  final String? ajuda;

  @override
  Widget build(BuildContext context) => TextField(
        controller: controller,
        keyboardType: inteiro ? TextInputType.number : const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: [inteiro ? FilteringTextInputFormatter.digitsOnly : ReaisInputFormatter()],
        decoration: InputDecoration(
          labelText: rotulo,
          prefixText: reais ? 'R\$ ' : null,
          hintText: reais ? '0,00' : null,
          helperText: ajuda,
          helperMaxLines: 2,
        ),
      );
}

class EscolhaCusto<T> extends StatelessWidget {
  const EscolhaCusto({super.key, required this.rotulo, required this.valor, required this.opcoes, required this.onChanged});
  final String rotulo;
  final T valor;
  final Map<T, String> opcoes;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) => DropdownButtonFormField<T>(
        initialValue: valor,
        isExpanded: true,
        menuMaxHeight: 360,
        decoration: InputDecoration(labelText: rotulo),
        items: [
          for (final o in opcoes.entries)
            DropdownMenuItem(value: o.key, child: Text(o.value, maxLines: 1, overflow: TextOverflow.ellipsis)),
        ],
        onChanged: (v) => v == null ? null : onChanged(v),
      );
}

/// A conta do custo, atualizada enquanto a pessoa digita.
class PreviaCusto extends StatelessWidget {
  const PreviaCusto(this.texto, {super.key});
  final String texto;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: NBSpacing.m),
        child: Semantics(
          liveRegion: true,
          child: Text(texto, style: NBText.corpo.copyWith(color: NBColors.verde, fontWeight: FontWeight.w700)),
        ),
      );
}
