import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants.dart';
import '../sheets/comum.dart';
import '../../core/providers/envelopes_provider.dart';
import '../../core/providers/plano_provider.dart';
import '../../core/providers/transacoes_provider.dart';
import '../../core/services/sugestao_envelope_service.dart';
import '../../core/plano/cartoes.dart';
import '../../core/plano/fatura_cartao.dart';
import '../../core/providers/cartoes_provider.dart';
import '../../ui/components/nb_components.dart';
import '../../ui/theme/nb_theme.dart';

/// Compra no crédito: qual cartão (com mais de um) e se foi parcelada.
class OpcoesCredito extends StatelessWidget {
  const OpcoesCredito({
    super.key,
    required this.cartoes,
    required this.cartaoId,
    required this.parcelas,
    required this.onCartao,
    required this.onParcelas,
  });
  final List<Cartao> cartoes;
  final String cartaoId;
  final int parcelas;
  final ValueChanged<String> onCartao;
  final ValueChanged<int> onParcelas;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (cartoes.length > 1) ...[
          const SizedBox(height: NBSpacing.l),
          Text('CARTÃO', style: NBText.eyebrow),
          const SizedBox(height: 6),
          Segmentado<String>(opcoes: {for (final c in cartoes) c.id: c.nome}, valor: cartaoId, onChanged: onCartao),
        ],
        const SizedBox(height: NBSpacing.l),
        Text('ESTA COMPRA FOI PARCELADA?', style: NBText.eyebrow),
        const SizedBox(height: 6),
        DropdownButtonFormField<int>(
          initialValue: parcelas,
          items: [
            const DropdownMenuItem(value: 1, child: Text('À vista')),
            for (var n = 2; n <= 12; n++) DropdownMenuItem(value: n, child: Text('Parcelada em ${n}x')),
          ],
          onChanged: (n) => onParcelas(n ?? 1),
        ),
      ]);
}

/// Envelope da compra, com a origem da pré-seleção (histórico ou IA).
class EscolhaEnvelope extends StatelessWidget {
  const EscolhaEnvelope({super.key, required this.envelopes, required this.envelopeId, required this.dica, required this.onEscolher});
  final List<Map<String, dynamic>> envelopes;
  final String? envelopeId;
  final String? dica;
  final ValueChanged<String> onEscolher;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const SizedBox(height: NBSpacing.l),
        Text(dica == null ? 'CATEGORIA' : 'CATEGORIA · ${dica!.toUpperCase()}', style: NBText.eyebrow),
        const SizedBox(height: 6),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final e in envelopes)
            ChipNB(
              rotulo: e['nome_envelope'] as String? ?? '',
              selecionado: envelopeId == e['id'],
              onTap: () => onEscolher(e['id'] as String),
            ),
        ]),
      ]);
}

/// Envelope para uma compra capturada (histórico da família ou Gemini Decision 2).
Future<EnvelopeSugerido?> sugerirParaCaptura(WidgetRef ref, String descricao, double valor) => sugerirEnvelope(
      descricao: descricao,
      valor: valor,
      envelopes: ref.read(envelopesViseisProvider).where((e) => !ehReserva(e) && !ehEnvelopeVa(e)).toList(),
      transacoes: ref.read(transacoesStreamProvider).valueOrNull ?? const [],
    );

/// Backend ainda sem o campo cartao_id: grava o cartão direto na transação
/// (só a coluna do cartão; não mexe em valor nem saldo).
Future<void> gravarCartaoSeFaltou(dynamic criada, String? cartaoId, Object? familiaId) async {
  if (cartaoId == null || criada is! Map || criada['cartao_id'] != null || criada['id'] == null) return;
  try {
    await supabase.from('transacoes').update({'cartao_id': cartaoId}).eq('id', criada['id']).eq('familia_id', familiaId!);
  } catch (e) {
    // A compra já foi lançada: só avisa (repetir criaria uma compra duplicada).
    avisar('Compra lançada, mas o cartão não foi gravado. Ela conta no cartão principal.', erro: true);
  }
}

/// Fatura da 2ª parcela: a seguinte à fatura em que a compra de hoje cai
/// (compra no dia do fechamento já vai para a fatura de dois meses depois).
/// [data] = dia da compra; sem ela, hoje.
String mesSegundaParcela(WidgetRef ref, String? cartaoId, {DateTime? data}) {
  final cartoes = ref.read(cartoesProvider).valueOrNull ?? const [Cartao.padrao];
  final c = cartoes.firstWhere((c) => c.id == cartaoId, orElse: () => cartoes.first);
  return somarMeses(c.mesVencDaCompra((data ?? DateTime.now()).toIso8601String().substring(0, 10)), 1);
}
