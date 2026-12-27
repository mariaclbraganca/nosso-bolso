import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants.dart';
import '../../../core/providers/patrimonio_provider.dart';
import '../../../core/providers/pin_provider.dart';
import '../../../ui/components/nb_components.dart';
import '../../../ui/theme/nb_theme.dart';
import '../../../ui/unicorn/unicorn.dart';
import '../sheets/comum.dart';
import 'widgets/form_patrimonio_sheet.dart';
import 'widgets/patrimonio_grafico.dart';
import 'widgets/patrimonio_ia_card.dart';
import 'widgets/patrimonio_pin_sheet.dart';
import 'widgets/patrimonio_meta_card.dart';
import 'package:nosso_bolso_v3/screens/planos/simulador_realocacao_screen.dart';
import '../../../core/providers/fixos_provider.dart';
import '../../ui/components/acima_do_teclado.dart';

part 'patrimonio_pecas.dart';

/// "Poupança · Nubank · 0,85% a.m." — tipo, banco e rendimento quando houver.
String subtituloConta(Map<String, dynamic> c) {
  final tipo = FormPatrimonioSheetTipos.nome(c['tipo'] as String?);
  final rend = (c['rendimento_mensal'] as num?)?.toDouble();
  return [
    tipo,
    if ((c['banco'] as String?)?.isNotEmpty ?? false) c['banco'] as String,
    if (rend != null && rend > 0) '${rend.toStringAsFixed(2).replaceAll('.', ',')}% a.m.',
  ].join(' · ');
}

class PatrimonioTab extends ConsumerWidget {
  const PatrimonioTab({super.key});

  void _abrirPin(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: NBColors.cartao,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const AcimaDoTeclado(child: PatrimonioPinSheet()),
    );
  }

  void _abrirForm(BuildContext context, [Map<String, dynamic>? conta]) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: NBColors.cartao,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => AcimaDoTeclado(child: FormPatrimonioSheet(contaParaEditar: conta)),
    );
  }

  Future<void> _excluirConta(BuildContext context, String id, String nome) async {
    final conf = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: NBColors.cartao,
        title: const Text('Excluir Ativo', style: TextStyle(color: NBColors.tinta)),
        content: Text('Deseja excluir "$nome" do seu patrimônio?', style: NBText.corpo),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Excluir', style: TextStyle(color: NBColors.estouro)),
          ),
        ],
      ),
    );
    if (conf == true) {
      try {
        await supabase.from('contas_patrimonio').delete().eq('id', id);
        avisar('Ativo excluído com sucesso.');
      } catch (e) {
        avisar(mensagemErro(e), erro: true);
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final configurado = ref.watch(pinConfiguradoProvider).valueOrNull ?? false;
    final desbloqueado = ref.watch(pinDesbloqueadoProvider);

    if (configurado && !desbloqueado) {
      return _protegido(context);
    }

    final contas = ref.watch(patrimonioProvider).valueOrNull ?? [];
    final total = ref.watch(totalPatrimonioProvider);
    final comMeta = contas.where((c) => ((c['meta_saldo'] as num?) ?? 0) > 0).toList();
    final saldoLivre = ref.watch(saldoLivreProvider);

    return ListView(
      padding: const EdgeInsets.fromLTRB(NBSpacing.margemTela, 12, NBSpacing.margemTela, 120),
      children: [
        CartaoNB(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text('PATRIMÔNIO LÍQUIDO CONSOLIDADO', style: NBText.eyebrow),
                  const Spacer(),
                  if (configurado)
                    IconButton(
                      icon: const Icon(Icons.lock_rounded, size: 18, color: NBColors.tintaSuave),
                      tooltip: 'Bloquear sessão',
                      onPressed: () => ref.read(pinNotifierProvider.notifier).bloquear(),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(brl(total), style: NBText.saldo.copyWith(color: NBColors.verde)),
            ],
          ),
        ),
        const SizedBox(height: NBSpacing.l),
        const PatrimonioGrafico(),
        const PatrimonioIaCard(),
        if (comMeta.isNotEmpty) ...[
          const CabecalhoSecao(titulo: 'Metas de saldo'),
          const SizedBox(height: NBSpacing.s),
          for (final c in comMeta)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: PatrimonioMetaCard(key: ValueKey(c['id']), conta: c, saldoLivre: saldoLivre),
            ),
          const SizedBox(height: NBSpacing.m),
        ],
        Row(
          children: [
            const Expanded(child: CabecalhoSecao(titulo: 'Bens e Contas')),
            if (!configurado)
              TextButton(
                onPressed: () => _abrirPin(context),
                child: const Text('Ativar PIN', style: TextStyle(color: NBColors.verde)),
              ),
          ],
        ),
        const SizedBox(height: NBSpacing.s),
        if (contas.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: UnicornVazio(
              type: UnicornType.astrix,
              titulo: 'Nenhum ativo cadastrado',
              texto: 'Cadastre suas contas bancárias, imóveis e investimentos para acompanhar seu crescimento.',
            ),
          )
        else
          for (final c in contas)
            _linhaConta(context, c),
        const SizedBox(height: NBSpacing.m),
        BotaoSecundario(rotulo: '+ Adicionar Ativo / Conta', onPressed: () => _abrirForm(context)),
        if (contas.isNotEmpty) ...[
          const SizedBox(height: NBSpacing.s),
          TextButton.icon(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SimuladorRealocacaoScreen())),
            icon: const Icon(Icons.swap_horiz_rounded),
            label: const Text('Simular realocação com as taxas do BCB'),
          ),
        ],
      ],
    );
  }
}
