import 'package:flutter/material.dart';
import '../../core/plano/cartoes.dart';
import '../../ui/components/nb_components.dart';
import '../../ui/theme/nb_theme.dart';

const formasDeCompra = {'credito': 'Crédito', 'pix': 'Pix/Débito', 'va': 'Vale-alimentação'};

/// Edição de compra: corrigir a forma de pagamento e, no crédito, o cartão.
class EditFormaCartao extends StatelessWidget {
  const EditFormaCartao({
    super.key,
    required this.forma,
    required this.cartaoId,
    required this.cartoes,
    required this.onForma,
    required this.onCartao,
  });
  final String forma;
  final String cartaoId;
  final List<Cartao> cartoes;
  final ValueChanged<String> onForma;
  final ValueChanged<String> onCartao;

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const SizedBox(height: NBSpacing.l),
      Text('FORMA DE PAGAMENTO', style: NBText.eyebrow),
      const SizedBox(height: 6),
      Segmentado<String>(opcoes: formasDeCompra, valor: forma, onChanged: onForma),
      if (forma == 'credito' && cartoes.length > 1) ...[
        const SizedBox(height: NBSpacing.m),
        Text('CARTÃO', style: NBText.eyebrow),
        const SizedBox(height: 6),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final c in cartoes)
            ChipNB(rotulo: c.nome, selecionado: c.id == cartaoId, onTap: () => onCartao(c.id)),
        ]),
      ],
    ]);
  }
}

/// Campos a mandar ao servidor quando a forma ou o cartão mudaram.
Map<String, dynamic> camposFormaCartao({
  required Map<String, dynamic> original,
  required String forma,
  required String cartaoId,
  required List<Cartao> cartoes,
}) {
  final c = cartoes.where((x) => x.id == cartaoId).firstOrNull;
  // O "Nubank" padrão não existe na tabela: crédito nele = sem cartao_id.
  final novoCartao = forma == 'credito' && c != null && c.id != Cartao.padrao.id ? c.id : null;
  final mudouForma = forma != (original['forma_pagamento'] ?? 'pix');
  final mudouCartao = forma == 'credito' && novoCartao != original['cartao_id'];
  return {
    if (mudouForma) 'forma_pagamento': forma,
    if (mudouCartao && novoCartao != null) 'cartao_id': novoCartao,
    if (mudouCartao && novoCartao == null) 'limpar_cartao': true,
  };
}

/// O que dizer ao salvar: numa compra parcelada, as próximas parcelas acompanham.
String avisoDaEdicao(Object? parcelas) => switch (parcelas) {
      'mudaram' => 'Transação atualizada. As próximas parcelas mudaram junto.',
      'sairam' => 'Transação atualizada. As próximas parcelas saíram do cartão.',
      'voltaram' => 'Transação atualizada. As próximas parcelas voltaram para o cartão.',
      _ => 'Transação atualizada com sucesso!',
    };
