part of 'sheet_envelope_detalhe.dart';

class SheetEnvelopeDetalhe extends ConsumerWidget {
  const SheetEnvelopeDetalhe({super.key, required this.envelopeId});
  final String envelopeId;

  Future<bool> _excluir(BuildContext context, WidgetRef ref, Map<String, dynamic> t) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: NBColors.cartao,
        title: Text('Mandar para a lixeira?', style: NBText.secao),
        content: Text('${t['descricao'] ?? 'Lançamento'} · ${brl((t['valor'] as num).toDouble())}. '
            'Dá para restaurar pela lixeira do Extrato.', style: NBText.corpo),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Excluir', style: TextStyle(color: NBColors.estouro)),
          ),
        ],
      ),
    );
    if (ok != true) return false;
    try {
      final p = perfilOuErro(ref);
      await ApiService.delete('/transacoes/${t['id']}', familiaId: p['familia_id'] as String);
      HapticFeedback.mediumImpact();
      avisar('Lançamento na lixeira.');
      return true;
    } catch (e) {
      avisar(mensagemErro(e), erro: true);
      return false;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final env = ref.watch(envelopesProvider).valueOrNull?.where((e) => e['id'] == envelopeId).firstOrNull;
    if (env == null) {
      return const SizedBox(height: 240, child: UnicornCarregando(texto: 'Abrindo a categoria…'));
    }
    // O saldo usa o orçado do mês aberto; editar continua com o valor padrão.
    final doMes = ref.watch(envelopesViseisProvider).where((e) => e['id'] == envelopeId).firstOrNull ?? env;
    final va = categoriaComVa(ref, doMes, ref.watch(gastosPorEnvelopeNoMesProvider)[envelopeId] ?? 0.0);
    final e = EstadoEnvelope(va.env, gastoMes: va.gasto);
    final transacoes = ref.watch(transacoesDoEnvelopeProvider(envelopeId));

    void trocar(Widget sheet) {
      final nav = Navigator.of(context);
      nav.pop();
      abrirSheet(nav.context, sheet);
    }

    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.85,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: NBSpacing.margemTela),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Text(e.emoji ?? '📦', style: const TextStyle(fontSize: 28)),
                    const SizedBox(width: NBSpacing.s),
                    Expanded(child: Text(e.nome, style: NBText.tituloTela.copyWith(fontSize: 24))),
                    IconButton(
                      tooltip: 'Editar categoria',
                      icon: const Icon(Icons.edit_outlined),
                      onPressed: () => trocar(SheetEnvelope(envelope: env)),
                    ),
                  ],
                ),
                const SizedBox(height: NBSpacing.s),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Saldo', style: NBText.legenda),
                          Text(brl(e.saldo),
                              style: NBText.saldo.copyWith(
                                  fontSize: 34, color: e.estourado ? NBColors.estouro : NBColors.tinta)),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text('Despesas do mês', style: NBText.legenda),
                        Text(brl(va.gasto), style: NBText.corpo.copyWith(fontWeight: FontWeight.w700)),
                        if (e.planejado > 0) Text('de ${brl(e.planejado, curto: true)}', style: NBText.legenda),
                      ],
                    ),
                  ],
                ),
                if (e.natureza == NaturezaEnvelope.consumo && e.planejado > 0) ...[
                  const SizedBox(height: NBSpacing.s),
                  BarraProgresso(
                    fracao: e.fracaoGasta,
                    cor: e.estourado ? NBColors.estouro : (e.noLimite ? NBColors.ambarBarra : NBColors.verde),
                  ),
                ],
                const SizedBox(height: NBSpacing.l),
                Row(
                  children: [
                    Expanded(
                      child: _Acao(Icons.tune_rounded, 'Orçamento', () => trocar(SheetOrcadoCategoria(envelopeId: envelopeId))),
                    ),
                    const SizedBox(width: NBSpacing.s),
                    Expanded(
                      child: _Acao(Icons.remove_rounded, 'Compra', () => trocarPorCompra(context, ref, envelopeInicial: envelopeId)),
                    ),
                    const SizedBox(width: NBSpacing.s),
                    Expanded(
                      child: _Acao(
                        Icons.swap_horiz_rounded,
                        'Transferir',
                        () => trocar(e.estourado
                            ? SheetRemanejar(destinoId: envelopeId)
                            : SheetRemanejar(origemId: envelopeId)),
                      ),
                    ),
                  ],
                ),
                if (e.natureza == NaturezaEnvelope.consumo)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: () {
                        final nav = Navigator.of(context)..pop();
                        nav.push(MaterialPageRoute(builder: (_) => const EscolherGastoTela()));
                      },
                      icon: const Icon(Icons.trending_down_rounded, size: 18),
                      label: const Text('Criar uma meta para gastar menos'),
                    ),
                  ),
                const SizedBox(height: NBSpacing.s),
                Text('Lançamentos', style: NBText.secao),
                const SizedBox(height: NBSpacing.s),
              ],
            ),
          ),
          Expanded(
            child: transacoes.when(
              loading: () => const UnicornCarregando(texto: 'Buscando lançamentos…'),
              error: (err, _) => UnicornErro(
                mensagem: 'Não consegui carregar os lançamentos.',
                onTentar: () => ref.invalidate(transacoesDoEnvelopeProvider(envelopeId)),
              ),
              data: (lista) => lista.isEmpty
                  ? const UnicornVazio(titulo: 'Nenhum lançamento ainda', texto: 'Os gastos desta categoria aparecem aqui.')
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(NBSpacing.margemTela, 0, NBSpacing.margemTela, NBSpacing.xxl),
                      itemCount: lista.length,
                      separatorBuilder: (_, __) => const Divider(),
                      itemBuilder: (_, i) {
                        final t = lista[i];
                        return Dismissible(
                          key: ValueKey(t['id']),
                          direction: DismissDirection.endToStart,
                          confirmDismiss: (_) => _excluir(context, ref, t),
                          background: Container(
                            color: NBColors.estouroClaro,
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.only(right: NBSpacing.xl),
                            child: const Icon(Icons.delete_outline_rounded, color: NBColors.estouro),
                          ),
                          child: _LinhaTransacao(t: t),
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
