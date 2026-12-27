part of 'sheet_envelope_detalhe.dart';

class _Acao extends StatelessWidget {
  const _Acao(this.icone, this.rotulo, this.onTap);
  final IconData icone;
  final String rotulo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48), padding: const EdgeInsets.symmetric(horizontal: 8)),
        icon: Icon(icone, size: 18),
        label: Text(rotulo, maxLines: 1, overflow: TextOverflow.ellipsis),
      );
}

class _LinhaTransacao extends StatelessWidget {
  const _LinhaTransacao({required this.t});
  final Map<String, dynamic> t;

  @override
  Widget build(BuildContext context) {
    final valor = (t['valor'] as num?)?.toDouble() ?? 0;
    final tipo = t['tipo'] as String? ?? '';
    final entra = tipo == 'abastecimento' || tipo == 'receita';
    final data = DateTime.tryParse(t['created_at']?.toString() ?? '')?.toLocal();
    final rotuloTipo = switch (tipo) {
      'abastecimento' => 'Abastecimento',
      'despesa_fixa' => 'Conta fixa',
      _ => null,
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: NBSpacing.s),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(t['descricao'] as String? ?? rotuloTipo ?? 'Gasto',
                    style: NBText.corpo.copyWith(fontWeight: FontWeight.w700), maxLines: 1, overflow: TextOverflow.ellipsis),
                Text(
                  [if (data != null) DateFormat("d MMM · HH:mm", 'pt_BR').format(data), if (rotuloTipo != null) rotuloTipo]
                      .join(' · '),
                  style: NBText.legenda,
                ),
              ],
            ),
          ),
          Text(entra ? brl(valor, sinal: true) : brl(-valor),
              style: NBText.corpo.copyWith(fontWeight: FontWeight.w700, color: entra ? NBColors.verde : NBColors.tinta)),
        ],
      ),
    );
  }
}
