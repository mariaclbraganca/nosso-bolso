import 'package:flutter/material.dart';
import '../../../ui/theme/nb_theme.dart';
import 'linhas.dart';

/// Campo de escrever com a pergunta sempre à vista, em cima, mesmo digitando.
class CampoGrande extends StatelessWidget {
  const CampoGrande(this.ctrl, {super.key, required this.pergunta, this.exemplo = '', this.limite, this.linhas = 1, this.valor = false, this.numero = false, this.foco = true});
  final TextEditingController ctrl;
  final String pergunta, exemplo;
  final int? limite;
  final int linhas;
  final bool valor, numero, foco;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(pergunta, style: grande),
          const SizedBox(height: 8),
          Semantics(
            label: pergunta,
            child: TextField(
              controller: ctrl,
              autofocus: foco,
              maxLength: limite,
              minLines: linhas,
              maxLines: linhas == 1 ? 1 : linhas + 4,
              textCapitalization: TextCapitalization.sentences,
              keyboardType: valor || numero ? const TextInputType.numberWithOptions(decimal: true) : linhas > 1 ? TextInputType.multiline : null,
              style: valor ? NBText.saldo.copyWith(fontSize: 30) : NBText.corpo.copyWith(fontSize: 18),
              decoration: InputDecoration(counterText: '', filled: true, fillColor: NBColors.cartao, prefixText: valor ? 'R\$ ' : null),
            ),
          ),
          if (exemplo.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text(exemplo, style: apoio)),
        ]),
      );
}
