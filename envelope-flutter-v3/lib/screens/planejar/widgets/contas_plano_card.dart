import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/plano/contas_lista.dart';
import '../../../core/plano/fatura_cartao.dart' show somarMeses;
import '../../../core/plano/plano_mensal.dart';
import '../../../core/providers/fixos_provider.dart';
import '../../../ui/components/nb_components.dart';
import '../../../ui/theme/nb_theme.dart';
import '../../home/widgets/home_cartao_saldo.dart' show nomeMes;
import '../../sheets/comum.dart' show idMongo;
import '../plano_acoes.dart';
import '../plano_acoes_itens.dart';
import '../sheets/sheet_conta_plano.dart';
import 'linha_plano.dart';

String diaMes(String iso) => '${iso.substring(8, 10)}/${iso.substring(5, 7)}';

/// Contas que vencem no mês: planejado ao lado do boleto e do que foi pago.
class ContasPlanoCard extends ConsumerWidget {
  const ContasPlanoCard({super.key, required this.plano});
  final PlanoMensal plano;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = plano;
    final acoes = PlanoAcoes(context, p.mes);
    final todos = ref.watch(fixosStreamProvider).valueOrNull ?? const <Map<String, dynamic>>[];
    return BlocoPlano(
      titulo: 'Contas de ${nomeMes(p.mes)}',
      total: p.totalContas,
      legenda: 'Vencem em ${nomeMes(p.mes)}. Já pago ${brl(p.pagoContas)} · falta pagar ${brl(p.totalContas - p.pagoContas)}',
      incluir: 'Incluir conta',
      onIncluir: () => abrirSheet(context, SheetContaPlano(mes: p.mes)),
      filhos: [
        for (final c in p.contas)
          LinhaPlano(
            key: ValueKey(c['origem'] == 'fixo' ? c['id'] : idMongo(c)),
            nome: c['nome'] as String? ?? 'Conta',
            valor: (c['valor'] as num?)?.toDouble() ?? 0,
            onValor: _aberta(c) ? (v) => acoes.trocarConta(c, v) : null,
            onTirar: _aberta(c) ? () => acoes.tirarConta(c) : null,
            abaixo: [
              Etiquetas(_etiquetas(c, comoFoiEstimada(c, todos))),
              ..._planejado(c),
              if (_aberta(c)) LinkPlano('Editar', () => abrirSheet(context, SheetContaPlano(mes: p.mes, conta: c))),
            ],
          ),
      ],
    );
  }

  /// Conta paga (ou com parte paga) não se troca aqui: mexeria no saldo.
  static bool _aberta(Map<String, dynamic> c) => c['pago'] != true && ((c['valor_pago'] as num?) ?? 0) <= 0;

  static List<SeloNB> _etiquetas(Map<String, dynamic> c, String? estimada) {
    final pago = c['pago_info'] as Map?, boleto = c['boleto'] as Map?;
    final parte = ((c['valor_pago'] as num?) ?? 0).toDouble();
    return [
      if (c['pago'] == true)
        seloBom(pago == null ? '✓ Pago' : '✓ Pago em ${diaMes('${pago['dia']}')} por ${pago['quem']}')
      else if (parte > 0)
        seloAviso('Pago ${brl(parte)}'),
      if (boleto != null)
        SeloNB('Boleto de ${boleto['quem']} · vence ${diaMes('${boleto['vencimento']}')}')
      else if (diaDaConta(c) < 99)
        SeloNB('Vence dia ${diaDaConta(c)}'),
      if (estimada != null) seloAviso('Estimado: $estimada'),
    ];
  }

  static List<Widget> _planejado(Map<String, dynamic> c) {
    final antes = (c['planejado'] as num?)?.toDouble(), agora = (c['valor'] as num?)?.toDouble() ?? 0;
    if (antes == null || (antes - agora).abs() < 0.005) return const [];
    return [Text('Planejado ${brl(antes)} · ${c['pago'] == true ? 'pago' : 'boleto'} ${brl(agora)}', style: NBText.legenda)];
  }
}

/// Faturas que vencem no mês: informação. No plano só entram as parcelas e
/// assinaturas, porque as compras já saíram das categorias.
class FaturasPlanoCard extends StatelessWidget {
  const FaturasPlanoCard({super.key, required this.plano});
  final PlanoMensal plano;

  @override
  Widget build(BuildContext context) {
    final p = plano, antes = nomeMes(somarMeses(p.mes, -1));
    final faturas = [for (final f in p.faturas) if (f.total > 0) f];
    if (faturas.isEmpty) return const SizedBox.shrink();
    return BlocoPlano(
      titulo: 'Faturas de ${nomeMes(p.mes)}',
      total: faturas.fold<double>(0.0, (s, f) => s + f.total),
      legenda: 'As compras já saíram das categorias de $antes. No plano de ${nomeMes(p.mes)} entram só as parcelas e '
          'assinaturas: ${brl(p.parcelas)}.',
      filhos: [
        for (final f in faturas)
          LinhaPlano(nome: f.nome, valor: f.total, abaixo: [
            Etiquetas([f.paga ? seloBom('✓ Pago') : SeloNB('Vence dia ${f.dia}')]),
            if (f.parcelas > 0)
              Text('Compras ${brl(f.total - f.parcelas)} · Parcelas e assinaturas ${brl(f.parcelas)}', style: NBText.legenda),
          ]),
      ],
    );
  }
}
