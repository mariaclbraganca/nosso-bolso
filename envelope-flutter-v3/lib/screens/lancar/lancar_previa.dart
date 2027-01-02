import 'package:flutter/material.dart';
import '../../ui/components/nb_components.dart';
import '../home/widgets/home_cartao_saldo.dart' show nomeMes;
import '../../core/plano/plano_mes.dart';
import 'package:flutter/services.dart';
import '../../ui/theme/nb_theme.dart';

/// Uma linha "Agora → Depois" da prévia.
typedef LinhaPrevia2 = ({String rotulo, double agora, double depois});

/// Prévia do efeito de um lançamento: Agora × Depois, alerta e parcelas.
class PreviaImpacto extends StatelessWidget {
  const PreviaImpacto({super.key, required this.titulo, required this.linhas, this.alerta, this.parcelas, this.nota, this.saldoFica = false});

  /// Dinheiro vivo: diz que o saldo da conta não muda.
  final bool saldoFica;
  final String titulo;
  final List<LinhaPrevia2> linhas;
  final String? alerta;
  final ({int total, double valor, double primeira, double soma, List<String> meses})? parcelas;
  final String? nota;

  @override
  Widget build(BuildContext context) {
    TextStyle num0(double v, {bool forte = false}) => NBText.corpo.copyWith(
          fontSize: 14,
          fontWeight: forte ? FontWeight.w700 : FontWeight.w400,
          color: v < 0 ? NBColors.estouro : (forte ? NBColors.tinta : NBColors.tintaSuave),
          decoration: forte ? null : TextDecoration.lineThrough,
          fontFeatures: const [FontFeature.tabularFigures()],
        );
    return Container(
      padding: const EdgeInsets.all(NBSpacing.m),
      decoration: BoxDecoration(color: NBColors.papel, borderRadius: BorderRadius.circular(12)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(titulo, style: NBText.rotulo),
          const SizedBox(height: 6),
          Row(children: [
            const Expanded(child: SizedBox()),
            SizedBox(width: 104, child: Text('AGORA', style: NBText.eyebrow, textAlign: TextAlign.right)),
            SizedBox(width: 104, child: Text('DEPOIS', style: NBText.eyebrow, textAlign: TextAlign.right)),
          ]),
          for (final l in linhas)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(children: [
                Expanded(child: Text(l.rotulo, style: NBText.corpo.copyWith(fontSize: 14))),
                SizedBox(width: 104, child: Text(brl(l.agora), style: num0(l.agora), textAlign: TextAlign.right)),
                SizedBox(
                    width: 104,
                    child: Text(brl(l.depois), style: num0(l.depois, forte: true), textAlign: TextAlign.right)),
              ]),
            ),
          if (saldoFica)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(children: [
                Expanded(child: Text('Saldo da conta', style: NBText.corpo.copyWith(fontSize: 14))),
                Text('não muda', style: NBText.rotulo.copyWith(fontSize: 14)),
              ]),
            ),
          if (alerta != null)
            Container(
              margin: const EdgeInsets.only(top: NBSpacing.s),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(color: NBColors.estouroClaro, borderRadius: BorderRadius.circular(8)),
              child: Text(alerta!, style: NBText.rotulo.copyWith(fontSize: 13, color: NBColors.estouro)),
            ),
          if (parcelas case final p?) ...[
            const Divider(height: NBSpacing.xl),
            Text(
                p.primeira == p.valor
                    ? 'Parcelamento: ${p.total}x de ${brl(p.valor)} (total ${brl(p.soma)})'
                    : 'Parcelamento: 1ª de ${brl(p.primeira)} + ${p.total - 1}x de ${brl(p.valor)} (total ${brl(p.soma)})',
                style: NBText.rotulo),
            const SizedBox(height: 6),
            Wrap(spacing: 5, runSpacing: 5, children: [
              for (var k = 0; k < p.meses.length; k++)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                  decoration: BoxDecoration(
                    color: k == 0 ? NBColors.verde : NBColors.reservaClaro,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(children: [
                    Text('${k + 1}/${p.total}',
                        style: TextStyle(fontSize: 10, color: k == 0 ? Colors.white : NBColors.reserva)),
                    Text(p.meses[k],
                        style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: k == 0 ? Colors.white : NBColors.reserva)),
                  ]),
                ),
            ]),
            const SizedBox(height: 6),
            Text(
              'Fatura em que cada parcela vence (dia 7). A 1ª entra no orçamento deste mês; '
              'as outras ${p.total - 1} reduzem o limite de compras dos meses seguintes.',
              style: NBText.legenda,
            ),
          ],
          if (nota != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text(nota!, style: NBText.legenda)),
        ],
      ),
    );
  }
}

const _abvMes = ['jan', 'fev', 'mar', 'abr', 'mai', 'jun', 'jul', 'ago', 'set', 'out', 'nov', 'dez'];
String abvMes(String mes) => _abvMes[int.parse(mes.substring(5, 7)) - 1];

/// Prévia da compra: pode gastar, envelope e a fatura do cartão escolhido.
/// Captura de outro mês só avisa que não entra no mês atual.
Widget? previaDaCompra({
  required LimiteMes? l,
  required Map<String, dynamic>? captura,
  required double total,
  required int parcelas,
  required String forma,
  required String? envelopeId,
  required ({String nome, double valor, String mes}) fatura,
}) {
  if (l == null || total <= 0) return null;
  final d0 = captura?['data_compra']?.toString() ?? '';
  final mesCaptura = d0.length >= 7 ? d0.substring(0, 7) : null;
  if (mesCaptura != null && mesCaptura != l.mes) {
    return CartaoNB(
      child: Text(
        'Esta compra é de ${nomeMes(mesCaptura)}: entra em ${nomeMes(mesCaptura)} '
        '${forma == 'credito' ? '(fatura ${fatura.nome}) ' : ''}e não conta no mês atual.',
        style: NBText.corpo.copyWith(fontSize: 13.5),
      ),
    );
  }
  final v = primeiraParcela(total, parcelas);
  if (forma == 'va') {
    final d = l.disponivelVa;
    return PreviaImpacto(
      titulo: 'Efeito desta compra',
      linhas: [(rotulo: 'Vale-alimentação disponível', agora: d, depois: d - v)],
      alerta: d - v < 0 ? 'O vale-alimentação não cobre esta compra: faltam ${brl(v - d)}.' : null,
    );
  }
  // Captura do Nubank já desconta como "pendente de envelope": tira ela antes.
  final jaContada = captura == null ? 0.0 : (captura['valor_total'] as num).toDouble();
  final agora = l.podeGastar + jaContada;
  final env = l.envelopes.where((e) => e['id'] == envelopeId).firstOrNull;
  final semOrcado = env != null && l.orcadoDe(env) <= 0;
  final dispEnv = env == null ? null : l.disponivelDe(env);
  return PreviaImpacto(
    saldoFica: forma == 'dinheiro',
    titulo: parcelas > 1 ? 'Efeito desta compra neste mês' : 'Efeito desta compra',
    linhas: [
      (rotulo: 'Pode gastar ainda no mês', agora: agora, depois: agora - v),
      if (env != null && !semOrcado) (rotulo: 'Categoria ${env['nome_envelope']}', agora: dispEnv!, depois: dispEnv - v),
      if (forma == 'credito') (rotulo: 'Fatura ${fatura.nome}', agora: fatura.valor, depois: fatura.valor + v),
    ],
    alerta: semOrcado
        ? '${env['nome_envelope']} não tem orçado: o gasto sai do que resta no mês.'
        : dispEnv != null && dispEnv - v < 0
            ? '${env!['nome_envelope']} fica ${brl(v - dispEnv)} acima do orçado.'
            : null,
    parcelas: parcelas > 1
        ? (total: parcelas, valor: valorParcela(total, parcelas), primeira: v, soma: total, meses: [for (var k = 0; k < parcelas; k++) abvMes(somarMeses(fatura.mes, k))])
        : null,
  );
}
