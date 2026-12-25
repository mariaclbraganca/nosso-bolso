import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/plano/fatura_cartao.dart' show somarMeses;
import '../../../core/plano/plano_mensal.dart';
import '../../../core/providers/plano_mensal_provider.dart';
import '../../../core/services/sugestao_orcamento_ia.dart';
import '../../../ui/components/nb_components.dart';
import '../../../ui/theme/nb_theme.dart';
import '../../home/widgets/home_cartao_saldo.dart' show nomeMes;
import 'linha_plano.dart';

/// Topo do Planejar: falta ou ainda pode distribuir, e de onde vem a conta.
class ResumoPlano extends StatelessWidget {
  const ResumoPlano({super.key, required this.plano});
  final PlanoMensal plano;

  @override
  Widget build(BuildContext context) {
    final p = plano, falta = p.resultado < -0.004;
    final claro = NBText.legenda.copyWith(color: const Color(0xE6FFFFFF));
    return Container(
      margin: const EdgeInsets.only(bottom: NBSpacing.m),
      padding: const EdgeInsets.all(NBSpacing.xl),
      decoration: BoxDecoration(color: falta ? NBColors.estouro : NBColors.verde, borderRadius: BorderRadius.circular(NBRadius.destaque)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(falta ? 'Falta para fechar ${nomeMes(p.mes)}' : 'Ainda pode distribuir', style: NBText.rotulo.copyWith(color: Colors.white)),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(brl(p.resultado.abs()), style: NBText.saldo.copyWith(color: Colors.white)),
        ),
        const SizedBox(height: 4),
        Text('Entra ${brl(p.entra)} · Sai ${brl(p.sai)}', style: claro.copyWith(fontWeight: FontWeight.w700)),
        Text('Contas ${brl(p.totalContas)} · Parcelas e assinaturas ${brl(p.parcelas)} · Categorias ${brl(p.totalCategorias)}', style: claro),
        if (p.semCobertura > 0) Text('Estimativas sem cobertura: ${brl(p.semCobertura)}', style: claro),
        if (p.alemDoOrcado > 0.004) Text('Já gasto além do orçado: ${brl(p.alemDoOrcado)}', style: claro),
      ]),
    );
  }
}

/// Rascunho do mês seguinte: de onde começam os valores que ninguém definiu.
class CartaoRascunho extends ConsumerStatefulWidget {
  const CartaoRascunho({super.key, required this.plano});
  final PlanoMensal plano;

  @override
  ConsumerState<CartaoRascunho> createState() => _CartaoRascunhoState();
}

class _CartaoRascunhoState extends ConsumerState<CartaoRascunho> {
  static final _pedindo = <String>{};
  String get _mes => widget.plano.mes;

  @override
  void initState() {
    super.initState();
    if (ref.read(sugestaoCarregadaProvider(_mes)) == null && _pedindo.add(_mes)) _pedir();
  }

  Future<void> _pedir() async {
    final mes = _mes, p = widget.plano;
    final guardar = ref.read(sugestaoCarregadaProvider(mes).notifier);
    final livre = p.entra - p.totalContas - p.parcelas;
    try {
      guardar.state = await SugestaoOrcamentoIa.pedir(
        resumos: [for (final r in ref.read(resumosPlanoProvider(mes))) if (r.media > 0) r],
        nomeMes: nomeMes(mes),
        disponivelParaCategorias: livre > 0 ? livre : 0,
      );
    } finally {
      _pedindo.remove(mes);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(sugestaoCarregadaProvider(_mes));
    final base = ref.watch(baseRascunhoProvider(_mes));
    final texto = switch ((base, s?.porIa)) {
      (BaseRascunho.astrix, null) => 'O Astrix está lendo os gastos dos últimos 3 meses. Por enquanto, os valores são a média.',
      (BaseRascunho.astrix, false) => 'O Astrix não respondeu agora: os valores são a média dos últimos 3 meses.',
      (BaseRascunho.astrix, true) => 'Ele preencheu ${nomeMes(_mes)} pelos gastos dos últimos 3 meses.',
      _ => 'Os valores que você ainda não definiu começam daqui.',
    };
    return BlocoPlano(
      titulo: 'Rascunho do Astrix',
      legenda: '$texto Mude, inclua ou tire o que quiser: o que você definir, ele não troca.',
      filhos: [
        const SizedBox(height: NBSpacing.s),
        DropdownButtonFormField<BaseRascunho>(
          initialValue: base,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Começar por'),
          items: [
            for (final b in BaseRascunho.values)
              DropdownMenuItem(value: b, child: Text(b == BaseRascunho.anterior ? 'Orçado de ${nomeMes(somarMeses(_mes, -1))}' : b.rotulo)),
          ],
          onChanged: (b) => ref.read(baseRascunhoProvider(_mes).notifier).state = b!,
        ),
      ],
    );
  }
}

/// Meses que dá para planejar: o de hoje e o seguinte.
class MesesDoPlano extends ConsumerWidget {
  const MesesDoPlano({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final aberto = ref.watch(mesPlanoProvider), hoje = mesDeHoje();
    final meses = {hoje, somarMeses(hoje, 1), aberto}.toList()..sort();
    return Wrap(spacing: NBSpacing.s, children: [
      for (final m in meses)
        ChipNB(
          rotulo: '${nomeMes(m)[0].toUpperCase()}${nomeMes(m).substring(1)}',
          selecionado: m == aberto,
          onTap: () => ref.read(mesPlanoProvider.notifier).state = m,
        ),
    ]);
  }
}
