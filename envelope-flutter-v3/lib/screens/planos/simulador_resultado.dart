part of 'simulador_realocacao_screen.dart';

class _Resultado extends StatelessWidget {
  const _Resultado({required this.valor, required this.taxaOrigem, required this.taxaDestino, required this.destino});
  final double valor;
  final double taxaOrigem;
  final double taxaDestino;
  final String destino;

  @override
  Widget build(BuildContext context) {
    final ganho12 = projetarValor(valor, taxaDestino, 12) - projetarValor(valor, taxaOrigem, 12);
    return CartaoNB(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text('Onde está × $destino', style: NBText.rotulo)),
            ],
          ),
          const SizedBox(height: NBSpacing.m),
          for (final meses in const [3, 6, 12])
            Padding(
              padding: const EdgeInsets.only(bottom: NBSpacing.s),
              child: Row(
                children: [
                  SizedBox(width: 64, child: Text('$meses meses', style: NBText.legenda)),
                  Expanded(child: Text(brl(projetarValor(valor, taxaOrigem, meses)), style: NBText.corpo.copyWith(fontSize: 14))),
                  Expanded(child: Text(brl(projetarValor(valor, taxaDestino, meses)), style: NBText.corpo.copyWith(fontSize: 14))),
                  Text(
                    brl(projetarValor(valor, taxaDestino, meses) - projetarValor(valor, taxaOrigem, meses), sinal: true),
                    style: NBText.rotulo.copyWith(fontSize: 13, color: ganho12 >= 0 ? NBColors.verde : NBColors.estouro),
                  ),
                ],
              ),
            ),
          const Divider(),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              UnicornWidget(type: UnicornType.astrix, size: 40, mood: ganho12 > 0 ? UnicornMood.celebrate : UnicornMood.focus),
              const SizedBox(width: NBSpacing.s),
              Expanded(
                child: Text(
                  ganho12 > 0
                      ? 'Em 12 meses, mover rende ${brl(ganho12)} a mais.'
                      : 'Onde está já rende igual ou mais. Não compensa mover.',
                  style: NBText.rotulo.copyWith(color: ganho12 > 0 ? NBColors.verde : NBColors.tinta),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
