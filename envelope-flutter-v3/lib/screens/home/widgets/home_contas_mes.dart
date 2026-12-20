import 'package:flutter/material.dart';
import '../../../core/plano/plano_mes.dart';
import '../../../ui/theme/nb_theme.dart';
import 'home_cartao_saldo.dart' show nomeMes;

/// Aviso do mês corrente: quanto ainda vai sair da reserva para terminar de
/// pagar as contas (e quanto cai se a receita prevista entrar). Só este mês:
/// a falta do mês seguinte fica no Orçamento.
class AvisoReservaDoMes extends StatelessWidget {
  const AvisoReservaDoMes({super.key, required this.limite});
  final LimiteMes limite;

  @override
  Widget build(BuildContext context) {
    final l = limite;
    final sai = l.caixa.aindaSaiNoMes;
    if (sai <= 0) return const SizedBox.shrink();
    final mes = nomeMes(l.mes);
    final aReceber = l.eventuaisAReceber;
    final valorAReceber = aReceber.fold(0.0, (s, r) => s + ((r['valor'] as num?) ?? 0));
    final nomes = aReceber.map((r) => ((r['nome'] as String?) ?? 'a receita').toLowerCase()).join(' e ');
    final cor = NBColors.ambarTexto;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(NBSpacing.l),
      decoration: BoxDecoration(color: NBColors.ambarClaro, borderRadius: BorderRadius.circular(NBRadius.cartao)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(mes.toUpperCase(), style: NBText.eyebrow.copyWith(color: cor)),
        const SizedBox(height: 2),
        Text('Vai sair da reserva: ${brl(sai)}', style: NBText.rotulo.copyWith(color: cor)),
        Text(
          'para terminar de pagar as contas de $mes'
          '${aReceber.isEmpty ? '' : ' · se $nomes cair: ${brl((sai - valorAReceber).clamp(0, double.infinity))}'}',
          style: NBText.corpo.copyWith(color: cor, fontSize: 13),
        ),
      ]),
    );
  }
}
