import 'package:flutter/material.dart';
import '../../core/plano/formas.dart';
import '../../ui/components/nb_components.dart';
import '../../ui/theme/nb_theme.dart';

/// Pergunta como a compra foi paga. [forma] null = ninguém sabe ainda: nada
/// vem marcado e a explicação diz o que cada escolha faz com o dinheiro.
class EscolhaForma extends StatelessWidget {
  const EscolhaForma({super.key, required this.forma, required this.onChanged});
  final String? forma;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(forma == null ? 'COMO ESTA COMPRA FOI PAGA?' : 'FORMA DE PAGAMENTO', style: NBText.eyebrow),
          const SizedBox(height: 6),
          SeletorForma(forma, onChanged: onChanged),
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

/// As formas em duas fileiras; no dinheiro, diz o que acontece com o saldo.
class SeletorForma extends StatelessWidget {
  const SeletorForma(this.forma, {super.key, this.opcoes = formasDeCompra, required this.onChanged});
  final String? forma;
  final Map<String, String> opcoes;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Segmentado<String>(opcoes: opcoes, valor: forma ?? '', onChanged: onChanged, porLinha: 2),
        if (forma == 'dinheiro') ...[
          const SizedBox(height: 6),
          Text(avisoDinheiro, style: NBText.legenda),
        ],
      ]);
}

/// Receita na conta ou em dinheiro vivo.
class ComoRecebeu extends StatelessWidget {
  const ComoRecebeu(this.forma, {super.key, required this.onChanged});
  final String forma;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: NBSpacing.l),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('COMO VOCÊ RECEBEU?', style: NBText.eyebrow),
          const SizedBox(height: 6),
          SeletorForma(forma == 'dinheiro' ? forma : 'pix', opcoes: formasDeReceita, onChanged: onChanged),
        ]),
      );
}
