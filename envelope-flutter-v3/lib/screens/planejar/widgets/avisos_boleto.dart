import 'package:flutter/material.dart';
import '../../../core/plano/plano_mensal.dart';
import '../../../ui/components/nb_components.dart';
import '../../../ui/theme/nb_theme.dart';
import '../../sheets/comum.dart';
import '../plano_acoes.dart';
import '../plano_acoes_itens.dart';
import '../sheets/sheet_boleto.dart';
import 'contas_plano_card.dart' show diaMes;

/// Boletos e pagamentos que o app não reconheceu sozinho. Não somam no plano
/// até alguém dizer que conta é.
class AvisosBoleto extends StatelessWidget {
  const AvisosBoleto({super.key, required this.plano});
  final PlanoMensal plano;

  @override
  Widget build(BuildContext context) => Column(children: [for (final a in plano.pendentes) _cartao(context, a)]);

  Widget _cartao(BuildContext context, Map<String, dynamic> a) {
    final pago = a['tipo'] == 'pago';
    return Padding(
      padding: const EdgeInsets.only(bottom: NBSpacing.m),
      child: CartaoNB(
        borda: NBColors.ambarBarra,
        larguraBorda: 1.5,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(pago ? 'Pagamento para confirmar' : 'Boleto para confirmar', style: NBText.secao),
          const SizedBox(height: NBSpacing.s),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: Text('${a['emissor']}', style: NBText.corpo.copyWith(fontWeight: FontWeight.w600))),
            const SizedBox(width: NBSpacing.s),
            Text(brl((a['valor'] as num).toDouble()), style: NBText.rotulo),
          ]),
          const SizedBox(height: 4),
          Text(_explica(a, pago), style: NBText.legenda),
          const SizedBox(height: NBSpacing.m),
          BotaoPrincipal(
            rotulo: pago ? 'Escolher a conta' : 'Dizer que conta é',
            onPressed: () => abrirSheet(context, SheetBoleto(aviso: a, mes: plano.mes)),
          ),
          TextButton(
            onPressed: () => PlanoAcoes(context, plano.mes).descartarAviso(a),
            child: const Text('Não reconheço', style: TextStyle(color: NBColors.estouro)),
          ),
        ]),
      ),
    );
  }

  static String _explica(Map<String, dynamic> a, bool pago) {
    final quem = a['quem'], sug = a['sugestao'], venc = a['vencimento'] as String?;
    if (pago) return 'Pago por $quem em ${diaMes('${a['dia']}')}. Diga qual conta foi paga.';
    final porque = switch (a['motivo']) {
      'outro_boleto' => 'A conta $sug já tem um boleto de outro valor.',
      'duas_contas' => 'Esta empresa cobra mais de uma conta sua.',
      _ => sug != null && venc != null
          ? 'Parece a conta $sug, que vence todo dia ${int.parse(venc.substring(8, 10))}.'
          : 'O aviso não traz o vencimento.',
    };
    return 'Emitido para $quem. $porque Não soma no plano até você confirmar.';
  }
}
