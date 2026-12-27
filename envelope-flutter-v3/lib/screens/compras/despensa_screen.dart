import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/casa_provider.dart';
import '../../core/providers/compras_gastos_provider.dart';
import '../../core/providers/compras_provider.dart';
import '../../core/services/api_service.dart';
import '../../ui/components/nb_components.dart';
import '../../ui/theme/nb_theme.dart';
import '../compras_gastos/acaba_tela.dart' show guardarProduto;
import '../cuidar/pecas/linhas.dart' show Linha;
import '../economia/economia_tela.dart';
import '../sheets/comum.dart';
import 'nfce_fluxo.dart';
import 'widgets/compras_falhas_card.dart';
import 'widgets/feedback_consumo_tab.dart';
import 'widgets/lista_compras_tab.dart';

/// Lista de compras sugerida, estoque (vem das notas fiscais) e as notas que
/// falharam na leitura.
class DespensaScreen extends ConsumerStatefulWidget {
  const DespensaScreen({super.key});

  @override
  ConsumerState<DespensaScreen> createState() => _DespensaScreenState();
}

class _DespensaScreenState extends ConsumerState<DespensaScreen> {
  var _estoque = false;

  Future<void> _dispensarFalhas() async {
    try {
      await ApiService.delete('/api/v1/compras/falhas', familiaId: perfilOuErro(ref)['familia_id'] as String);
      ref.invalidate(comprasFalhasProvider);
    } catch (e) {
      avisar(mensagemErro(e), erro: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final falhas = ref.watch(comprasFalhasProvider).valueOrNull ?? const [];
    final feedback = ref.watch(feedbackPendenteProvider).valueOrNull ?? const [];
    return Scaffold(
      appBar: AppBar(title: Text('Lista do mercado', style: NBText.secao), actions: [
        TextButton(onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const EconomiaTela())), child: const Text('Preços')),
      ]),
      body: SafeArea(
        bottom: false,
        child: Column(children: [
          if (falhas.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(NBSpacing.margemTela, 8, NBSpacing.margemTela, 0),
              child: ComprasFalhasCard(falhas: falhas, onTentarDeNovo: (url) => processarNota(ref, url), onDispensar: _dispensarFalhas),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: NBSpacing.margemTela, vertical: 8),
            child: Segmentado<bool>(
              opcoes: {false: 'Lista de compras', true: feedback.isEmpty ? 'Estoque' : 'Estoque (${feedback.length})'},
              valor: _estoque,
              onChanged: (v) => setState(() => _estoque = v),
            ),
          ),
          Expanded(child: _estoque ? const FeedbackConsumoTab() : const ListaComprasTab(topo: FaltaEmCasa())),
        ]),
      ),
    );
  }
}

/// O que acabou na despensa e o que mais a família pôs na lista.
class FaltaEmCasa extends ConsumerWidget {
  const FaltaEmCasa({super.key});

  Future<void> _comprei(WidgetRef ref, List<String> itens) async {
    try {
      await ref.read(casaProvider.notifier).marcar({for (final k in itens) k: {'tem': true}});
      avisar(itens.length == 1 ? '${ref.read(casaProvider).valueOrNull?.nome(itens.first)} voltou para a despensa.' : 'Tudo voltou para a despensa.');
    } catch (e) {
      avisar('Não consegui salvar. ${mensagemErro(e)}', erro: true);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final casa = ref.watch(casaProvider).valueOrNull ?? const Casa({}), falta = casa.paraComprar;
    final outros = ref.watch(reporNaListaProvider), hoje = DateTime.now();
    if (falta.isEmpty && outros.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: NBSpacing.l),
      child: CartaoNB(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('Para comprar', style: NBText.secao),
          for (final (i, k) in falta.indexed)
            Linha(casa.nome(k), traco: i > 0, fim: TextButton(onPressed: () => _comprei(ref, [k]), child: const Text('Comprei'))),
          for (final (i, p) in outros.indexed)
            Linha(p.nome, traco: i > 0 || falta.isNotEmpty, fim: TextButton(onPressed: () => guardarProduto(ref, p, p.comprei(hoje), '${p.nome}: anotei a compra de hoje.'), child: const Text('Comprei'))),
          if (falta.length > 1) BotaoSecundario(rotulo: outros.isEmpty ? 'Comprei tudo' : 'Comprei toda a comida', onPressed: () => _comprei(ref, falta)),
        ]),
      ),
    );
  }
}
