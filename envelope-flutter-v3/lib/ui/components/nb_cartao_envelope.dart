part of 'nb_components.dart';

/// Cartão de envelope com os 5 estados: consumo normal, no limite (>85%),
/// estourado, reserva (acumula) e objetivo (progresso até a meta).
class CartaoEnvelope extends StatelessWidget {
  const CartaoEnvelope({
    super.key,
    required this.env,
    this.gastoMes = 0.0,
    this.onTap,
    this.onLongPress,
  });
  final Map<String, dynamic> env;
  final double gastoMes;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final e = EstadoEnvelope(env, gastoMes: gastoMes);
    final estourado = e.estourado;

    final Color corValor = estourado
        ? NBColors.estouro
        : switch (e.natureza) {
            NaturezaEnvelope.consumo => NBColors.tinta,
            NaturezaEnvelope.reserva => NBColors.reserva,
            NaturezaEnvelope.objetivo => NBColors.ambarTexto,
          };

    Widget? barra;
    late final Widget legenda;

    if (estourado) {
      barra = const BarraProgresso(fracao: 1, cor: NBColors.estouro, trilho: NBColors.estouro);
      legenda = Text(
        e.natureza == NaturezaEnvelope.consumo ? '${brl(-e.restante, curto: true)} acima do orçado' : 'Estourou · remanejar',
        style: NBText.legenda.copyWith(color: NBColors.estouro, fontWeight: FontWeight.w700),
      );
    } else {
      switch (e.natureza) {
        case NaturezaEnvelope.consumo:
          if (e.semPlanejamento) {
            legenda = Text(e.estimativa > 0 ? 'Estimativa de ${brl(e.estimativa)}' : 'Sem orçamento definido', style: NBText.legenda);
          } else {

            final pct = (e.fracaoGasta * 100).round();
            barra = BarraProgresso(fracao: e.fracaoGasta, cor: e.noLimite ? NBColors.ambarBarra : NBColors.verde);
            legenda = e.noLimite
                ? Text('$pct% do orçamento · atenção', style: NBText.legenda.copyWith(color: NBColors.ambarTexto, fontWeight: FontWeight.w700))
                : Text('$pct% do orçamento (${brl(e.planejado, curto: true)})', style: NBText.legenda);
          }
        case NaturezaEnvelope.reserva:
          legenda = Text(
            e.planejado > 0 ? 'Acumula · +${brl(e.planejado, curto: true)}' : 'Acumula',
            style: NBText.legenda,
          );
        case NaturezaEnvelope.objetivo:
          if (e.objetivo > 0) {
            barra = BarraProgresso(fracao: e.fracaoObjetivo, cor: NBColors.ambar);
            legenda = Text('${(e.fracaoObjetivo * 100).round()}% de ${brl(e.objetivo, curto: true)}', style: NBText.legenda);
          } else {
            legenda = Text('Objetivo', style: NBText.legenda);
          }
      }
    }

    final semCentavos = e.natureza != NaturezaEnvelope.consumo && !estourado;

    return Semantics(
      button: onTap != null,
      label: '${e.nome}, ${brl(e.saldo)}',
      child: Material(
        color: NBColors.cartao,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(NBRadius.cartao),
          side: BorderSide(color: estourado ? NBColors.estouro : NBColors.linha, width: estourado ? 1.5 : 1),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          onLongPress: onLongPress,
          child: Stack(
            children: [
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                child: AbaEnvelope(cor: estourado ? NBColors.estouroClaro : e.natureza.aba),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 26, 14, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(e.nome, style: NBText.rotulo, maxLines: 1, overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 8),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      // Consumo mostra o que resta do teto; reserva e objetivo, o saldo guardado.
                      child: Text(
                        brl(e.natureza == NaturezaEnvelope.consumo ? (e.semPlanejamento ? -e.gastoMes : e.restante) : e.saldo,
                            curto: semCentavos),
                        style: NBText.valorCartao.copyWith(color: corValor),
                      ),
                    ),
                    if (barra != null) ...[const SizedBox(height: 8), barra],
                    const SizedBox(height: 8),
                    legenda,
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Topo de bottom sheet: título grande + apoio opcional.
class TopoSheet extends StatelessWidget {
  const TopoSheet({super.key, required this.titulo, this.subtitulo});
  final String titulo;
  final String? subtitulo;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(titulo, style: NBText.tituloTela.copyWith(fontSize: 24)),
        if (subtitulo != null) ...[
          const SizedBox(height: 4),
          Text(subtitulo!, style: NBText.corpo.copyWith(color: NBColors.tintaSuave, fontSize: 14)),
        ],
      ],
    );
  }
}
