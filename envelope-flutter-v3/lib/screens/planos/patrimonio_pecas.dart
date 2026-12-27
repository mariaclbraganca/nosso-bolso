part of 'patrimonio_tab.dart';

extension _Pecas on PatrimonioTab {
  Widget _protegido(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(NBSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.lock_outline_rounded, size: 56, color: NBColors.tintaSuave),
            const SizedBox(height: 16),
            Text('Patrimônio Protegido', style: NBText.tituloTela),
            const SizedBox(height: 8),
            const Text(
              'Digite seu PIN de segurança para visualizar seus investimentos e saldo consolidado.',
              textAlign: TextAlign.center,
              style: TextStyle(color: NBColors.tintaSuave),
            ),
            const SizedBox(height: 24),
            BotaoPrincipal(rotulo: 'Desbloquear com PIN', onPressed: () => _abrirPin(context)),
          ],
        ),
      ),
    );
  }

  Widget _linhaConta(BuildContext context, Map<String, dynamic> c) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: CartaoNB(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(c['nome'] as String? ?? 'Ativo', style: NBText.secao),
                  const SizedBox(height: 2),
                  Text(subtituloConta(c), style: NBText.legenda),
                ],
              ),
            ),
            Text(
              brl((c['saldo_atual'] as num?)?.toDouble() ?? 0.0),
              style: NBText.valorCartao.copyWith(color: NBColors.tinta),
            ),
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert_rounded, size: 20, color: NBColors.tintaSuave),
              color: NBColors.cartao,
              onSelected: (val) {
                if (val == 'editar') _abrirForm(context, c);
                if (val == 'simular') {
                  Navigator.of(context).push(MaterialPageRoute(builder: (_) => SimuladorRealocacaoScreen(contaInicial: c)));
                }
                if (val == 'excluir') _excluirConta(context, c['id'] as String, c['nome'] as String? ?? '');
              },
              itemBuilder: (ctx) => [
                const PopupMenuItem(value: 'editar', child: Text('Editar')),
                const PopupMenuItem(value: 'simular', child: Text('Simular realocação')),
                const PopupMenuItem(
                  value: 'excluir',
                  child: Text('Excluir', style: TextStyle(color: NBColors.estouro)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
