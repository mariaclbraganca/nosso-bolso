import 'package:flutter/material.dart';
import '../../ui/components/nb_components.dart';
import '../../ui/theme/nb_theme.dart';

/// Pergunta como a compra foi paga. [forma] null = ninguém sabe ainda: nada
/// vem marcado e a explicação diz o que cada escolha faz com o dinheiro.
class EscolhaForma extends StatelessWidget {
  const EscolhaForma({super.key, required this.forma, required this.onChanged});
  final String? forma;
  final ValueChanged<String> onChanged;

  static const _formas = {'credito': 'Crédito', 'pix': 'Pix/Débito', 'va': 'Vale-alimentação'};

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(forma == null ? 'COMO ESTA COMPRA FOI PAGA?' : 'FORMA DE PAGAMENTO', style: NBText.eyebrow),
          const SizedBox(height: 6),
          Segmentado<String>(opcoes: _formas, valor: forma ?? '', onChanged: onChanged),
          if (forma == null) ...[
            const SizedBox(height: 6),
            Text(
              'Não consegui ler no cupom. Crédito vai para a fatura. Pix e débito saem do saldo agora.',
              style: NBText.legenda,
            ),
          ],
        ],
      );
}
