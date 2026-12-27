part of 'nb_components.dart';

/// Linha "rótulo ......... valor" para prévias de saldo.
class LinhaPrevia extends StatelessWidget {
  const LinhaPrevia({super.key, required this.rotulo, required this.valor, this.corValor = NBColors.tinta});
  final String rotulo;
  final double valor;
  final Color corValor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(rotulo, style: NBText.corpo.copyWith(color: NBColors.tintaSuave, fontSize: 14))),
          Text(brl(valor), style: NBText.corpo.copyWith(fontWeight: FontWeight.w700, color: valor < 0 ? NBColors.estouro : corValor)),
        ],
      ),
    );
  }
}

/// Cabeçalho de seção com ação opcional à direita.
class CabecalhoSecao extends StatelessWidget {
  const CabecalhoSecao({super.key, required this.titulo, this.acao, this.onAcao, this.iconeAcao});
  final String titulo;
  final String? acao;
  final VoidCallback? onAcao;
  final IconData? iconeAcao;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(titulo, style: NBText.secao)),
        if (acao != null)
          TextButton.icon(
            onPressed: onAcao,
            style: TextButton.styleFrom(minimumSize: const Size(44, 44)),
            icon: Icon(iconeAcao ?? Icons.chevron_right_rounded, size: 16),
            label: Text(acao!),
          ),
      ],
    );
  }
}

Future<T?> abrirSheet<T>(BuildContext context, Widget sheet) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => AcimaDoTeclado(child: sheet),
  );
}
