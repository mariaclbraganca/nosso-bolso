import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/plano/plano_mes.dart';
import '../../../core/providers/mes_provider.dart';
import '../../../core/providers/plano_provider.dart';
import '../../../core/providers/transacoes_provider.dart';
import '../../../core/providers/usuarios_provider.dart';
import '../../../ui/theme/nb_theme.dart';
import 'home_contas_mes.dart';
import 'home_faturas_cartoes.dart';

/// Último dia útil do mês 'YYYY-MM' (sem feriados), como "30/10".
String ultimoDiaUtil(String mes) {
  final d = DateTime(int.parse(mes.substring(0, 4)), int.parse(mes.substring(5, 7)) + 1, 0);
  var dia = d;
  while (dia.weekday == DateTime.saturday || dia.weekday == DateTime.sunday) {
    dia = dia.subtract(const Duration(days: 1));
  }
  return '${dia.day}/${dia.month.toString().padLeft(2, '0')}';
}

const _mesesNome = ['janeiro', 'fevereiro', 'março', 'abril', 'maio', 'junho', 'julho', 'agosto', 'setembro', 'outubro', 'novembro', 'dezembro'];
String nomeMes(String mes) => _mesesNome[int.parse(mes.substring(5, 7)) - 1];

/// Card principal do Início: quanto ainda dá para gastar no mês.
class HomeCartaoSaldo extends ConsumerWidget {
  const HomeCartaoSaldo({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mes = ref.watch(mesAtualProvider);
    final limite = ref.watch(limiteMesProvider);
    final aoVivo = _ultimoLancamento(ref);

    return limite.when(
      loading: () => _Casca(
        negativo: false,
        filhos: [
          Text('PODE GASTAR AINDA EM ${nomeMes(mes).toUpperCase()}', style: _eyebrow),
          const SizedBox(height: 12),
          const LinearProgressIndicator(color: Colors.white, backgroundColor: Color(0x33FFFFFF)),
        ],
      ),
      error: (e, _) => _Casca(
        negativo: false,
        filhos: [
          Text('PODE GASTAR AINDA', style: _eyebrow),
          const SizedBox(height: 6),
          Text('Não consegui calcular agora. Puxe a tela para atualizar.', style: NBText.corpo.copyWith(color: Colors.white)),
        ],
      ),
      data: (l) => CartaoDisponivel(limite: l, aoVivo: aoVivo),
    );
  }

  String? _ultimoLancamento(WidgetRef ref) {
    final eu = ref.watch(perfilUsuarioLogadoProvider).valueOrNull?['id'];
    // Mais recente primeiro pela hora do lançamento (a lista vem pela data da compra).
    final txs = [...ref.watch(transacoesComDetalhesProvider)]
      ..sort((a, b) => (b['created_at']?.toString() ?? '').compareTo(a['created_at']?.toString() ?? ''));
    final agora = DateTime.now();
    for (final t in txs) {
      final criado = DateTime.tryParse(t['created_at']?.toString() ?? '')?.toLocal();
      if (criado == null || agora.difference(criado).inMinutes > 30) continue;
      if (t['tipo'] != 'despesa' && t['tipo'] != 'receita') continue;
      final quem = t['usuario_id'] == eu ? 'Você' : (t['usuarios']?['nome'] as String? ?? 'Alguém').split(' ').first;
      final min = agora.difference(criado).inMinutes;
      return '$quem lançou ${brl((t['valor'] as num).toDouble())} ${min < 2 ? 'agora' : 'há $min min'}';
    }
    return null;
  }
}

final _eyebrow = NBText.eyebrow.copyWith(color: const Color(0xDDFFFFFF));

class _Casca extends StatelessWidget {
  const _Casca({required this.negativo, required this.filhos});
  final bool negativo;
  final List<Widget> filhos;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(NBSpacing.xl),
        decoration: BoxDecoration(
          color: negativo ? NBColors.estouro : NBColors.verde,
          borderRadius: BorderRadius.circular(NBRadius.destaque),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: filhos),
      );
}

/// Pode gastar ainda (orçado − gasto); logo abaixo o aviso da reserva do mês,
/// as contas do mês com a fatura em formação e o VA.
class CartaoDisponivel extends StatelessWidget {
  const CartaoDisponivel({super.key, required this.limite, this.aoVivo});
  final LimiteMes limite;
  final String? aoVivo;

  @override
  Widget build(BuildContext context) {
    final l = limite;
    final gasto = l.gastoNoOrcamento + l.pendenteDeEnvelope;
    final usado = l.totalOrcado > 0 ? (gasto / l.totalOrcado).clamp(0.0, 1.0) : 1.0;
    const branco = Colors.white;
    final legenda = NBText.legenda.copyWith(color: const Color(0xE6FFFFFF));

    return Column(
      children: [
        _Casca(
          negativo: l.podeGastar < 0,
          filhos: [
            Text('PODE GASTAR AINDA EM ${nomeMes(l.mes).toUpperCase()}', style: _eyebrow),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(brl(l.podeGastar), style: NBText.saldo.copyWith(color: branco)),
            ),
            Text(
              l.podeGastar < 0
                  ? 'Acima do orçamento de ${brl(l.totalOrcado)} · já gastou ${brl(gasto)}'
                  : 'do orçamento de ${brl(l.totalOrcado)} · já gastou ${brl(gasto)}'
                      '${l.pendenteDeEnvelope > 0 ? ' (${brl(l.pendenteDeEnvelope)} pendente de categoria)' : ''}',
              style: legenda,
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(value: usado, minHeight: 8, color: branco, backgroundColor: const Color(0x38FFFFFF)),
            ),
            if (l.foraDoOrcamento > 0.004) ...[
              const SizedBox(height: 8),
              Text('Fora do orçamento: ${brl(l.foraDoOrcamento)} em categorias sem orçado', style: legenda),
            ],
            if (l.semCobertura > 0.004) ...[
              const SizedBox(height: 8),
              Text(
                'Estimativas sem cobertura: ${brl(l.semCobertura)}'
                '${l.estimativaAcimaDoQueResta > 0.004 ? '. Passa ${brl(l.estimativaAcimaDoQueResta)} do que resta.' : ''}',
                style: legenda,
              ),
            ],
            if (aoVivo != null) ...[
              const SizedBox(height: 8),
              Text(aoVivo!, style: legenda, maxLines: 1, overflow: TextOverflow.ellipsis),
            ],
          ],
        ),
        const SizedBox(height: NBSpacing.m),
        AvisoReservaDoMes(limite: l),
        const SizedBox(height: NBSpacing.m),
        const HomeFaturasCartoes(),
      ],
    );
  }
}
