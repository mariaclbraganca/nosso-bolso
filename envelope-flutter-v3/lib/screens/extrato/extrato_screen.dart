import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/mes_provider.dart';
import '../../core/providers/transacoes_provider.dart';
import '../../ui/components/nb_components.dart';
import '../../ui/theme/nb_theme.dart';
import '../retrospectiva/retrospectiva_screen.dart';
import 'exportar_dialog.dart';
import 'lixeira_screen.dart';
import 'relatorios_tab.dart';
import 'resumo_mensal_screen.dart';
import 'widgets/extrato_filtros_bar.dart';
import '../../core/providers/cartoes_provider.dart';
import '../../core/providers/envelopes_provider.dart';
import '../../core/providers/plano_provider.dart' show ehEnvelopeVa;
import '../planos/planos_screen.dart' show TituloMes;
import 'widgets/extrato_lista_view.dart';
import 'widgets/extrato_resumo_header.dart';
import 'widgets/saldo_contas.dart';

enum AbaExtrato { despesas, receitas, relatorios }

class ExtratoScreen extends ConsumerStatefulWidget {
  const ExtratoScreen({super.key, this.naBarra = false});

  /// Aberta como aba da barra (sem seta de voltar).
  final bool naBarra;

  @override
  ConsumerState<ExtratoScreen> createState() => _ExtratoScreenState();
}

class _ExtratoScreenState extends ConsumerState<ExtratoScreen> {
  AbaExtrato _aba = AbaExtrato.despesas;
  final _buscaCtrl = TextEditingController();
  String _termoBusca = '';
  Timer? _debounce;
  String? _envelopeFiltroId;
  String? _usuarioFiltroId;
  String? _formaFiltro; // null | 'pix' | 'va' | 'dinheiro' | id do cartão

  @override
  void dispose() {
    _debounce?.cancel();
    _buscaCtrl.dispose();
    super.dispose();
  }

  void _onBuscaChanged(String q) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      if (mounted) setState(() => _termoBusca = q.trim());
    });
  }

  @override
  Widget build(BuildContext context) {
    final mes = ref.watch(mesAtualProvider);
    final todasTransacoes = ref.watch(transacoesComDetalhesProvider);
    final porCartao = ref.watch(cartaoPorTransacaoProvider);
    final idsVa = {for (final e in ref.watch(envelopesProvider).valueOrNull ?? const <Map<String, dynamic>>[]) if (ehEnvelopeVa(e)) e['id']};

    final transacoesAba = todasTransacoes.where((t) {
      final tipo = t['tipo'] as String? ?? 'despesa';
      if (_aba == AbaExtrato.despesas) return tipo == 'despesa';
      if (_aba == AbaExtrato.receitas) return tipo == 'receita';
      return true;
    }).where((t) => _formaFiltro == null || formaNoExtrato(t, porCartao, idsVa) == _formaFiltro).toList();

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: !widget.naBarra,
        title: const TituloMes(),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert_rounded),
            color: NBColors.cartao,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(NBRadius.cartao)),
            onSelected: (val) {
              if (val == 'meses') {
                Navigator.push(context, MaterialPageRoute(builder: (_) => const RetrospectivaScreen()));
              } else if (val == 'resumo') {
                Navigator.push(context, MaterialPageRoute(builder: (_) => const ResumoMensalScreen()));
              } else if (val == 'lixeira') {
                Navigator.push(context, MaterialPageRoute(builder: (_) => const LixeiraScreen()));
              } else if (val == 'exportar') {
                showDialog(context: context, builder: (_) => ExportarDialog(transacoes: todasTransacoes, mes: mes));
              }
            },
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'meses', child: Row(children: [Icon(Icons.history_rounded, size: 18), SizedBox(width: 10), Text('Meses fechados')])),
              const PopupMenuItem(value: 'resumo', child: Row(children: [Icon(Icons.pie_chart_outline_rounded, size: 18), SizedBox(width: 10), Text('Relatórios do mês')])),
              const PopupMenuItem(value: 'exportar', child: Row(children: [Icon(Icons.download_rounded, size: 18), SizedBox(width: 10), Text('Exportar PDF ou CSV')])),
              const PopupMenuDivider(),
              const PopupMenuItem(value: 'lixeira', child: Row(children: [Icon(Icons.delete_outline_rounded, size: 18, color: NBColors.estouro), SizedBox(width: 10), Text('Lixeira', style: TextStyle(color: NBColors.estouro))])),
            ],
          ),
        ],
      ),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: NBSpacing.margemTela),
              child: Segmentado<AbaExtrato>(
                opcoes: const {
                  AbaExtrato.despesas: 'Despesas',
                  AbaExtrato.receitas: 'Receitas',
                  AbaExtrato.relatorios: 'Relatórios',
                },
                valor: _aba,
                // Filtro de cartão/envelope é de despesa: ao trocar de aba ele
                // sai, senão a aba Receitas abre vazia (receita não tem nenhum).
                onChanged: (a) => setState(() {
                  _aba = a;
                  _envelopeFiltroId = null;
                  _formaFiltro = null;
                }),
              ),
            ),
            const SizedBox(height: 10),
            if (_aba == AbaExtrato.relatorios)
              const Expanded(child: RelatoriosTab())
            else
              Expanded(
                child: RefreshIndicator(
                  color: NBColors.verde,
                  onRefresh: () async => ref.invalidate(transacoesStreamProvider),
                  child: ListView(
                    padding: const EdgeInsets.only(bottom: 120),
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: NBSpacing.margemTela),
                        child: Column(children: [
                          SaldoContas(usuarioId: _usuarioFiltroId, onEscolher: (id) => setState(() => _usuarioFiltroId = id)),
                          const ExtratoResumoHeader(),
                        ]),
                      ),
                      const SizedBox(height: 12),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: NBSpacing.margemTela),
                        child: TextField(
                          controller: _buscaCtrl,
                          onChanged: _onBuscaChanged,
                          style: NBText.corpo,
                          decoration: InputDecoration(
                            hintText: 'Buscar por descrição ou categoria...',
                            prefixIcon: const Icon(Icons.search_rounded, size: 20),
                            suffixIcon: _buscaCtrl.text.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(Icons.clear_rounded, size: 18),
                                    onPressed: () {
                                      _buscaCtrl.clear();
                                      setState(() => _termoBusca = '');
                                    },
                                  )
                                : null,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (_aba == AbaExtrato.despesas) ExtratoFiltrosBar(
                        envelopeFiltroId: _envelopeFiltroId,
                        usuarioFiltroId: _usuarioFiltroId,
                        onEnvelopeChanged: (id) => setState(() => _envelopeFiltroId = id),
                        onUsuarioChanged: (id) => setState(() => _usuarioFiltroId = id),
                        formaFiltro: _formaFiltro,
                        onFormaChanged: (f) => setState(() => _formaFiltro = f),
                      ),
                      ExtratoListaView(
                        transacoes: transacoesAba,
                        termoBusca: _termoBusca,
                        envelopeFiltroId: _envelopeFiltroId,
                        usuarioFiltroId: _usuarioFiltroId,
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
