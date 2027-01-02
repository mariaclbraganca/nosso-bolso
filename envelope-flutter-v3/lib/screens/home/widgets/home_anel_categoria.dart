import 'package:flutter/material.dart';
import '../../../core/plano/grupos_categorias.dart';
import '../../../ui/theme/nb_theme.dart';

String nomeDaCategoria(Map<String, dynamic> e) => e['nome_envelope'] as String? ?? 'Categoria';
String _emoji(Map<String, dynamic> e) => e['emoji'] as String? ?? '📦';

/// Categoria do plano: o anel enche conforme o gasto do mês.
class AnelDaCategoria extends StatelessWidget {
  const AnelDaCategoria({super.key, required this.env, required this.gasto, this.onTap, this.onLongPress});
  final Map<String, dynamic> env;
  final double gasto;
  final VoidCallback? onTap, onLongPress;

  @override
  Widget build(BuildContext context) {
    final a = AnelCategoria(env, gasto), nome = nomeDaCategoria(env);
    final (barra, texto) = switch (a.tom) {
      TomAnel.normal => (NBColors.verde, NBColors.tintaSuave),
      TomAnel.atencao => (NBColors.ambarBarra, NBColors.ambarTexto),
      TomAnel.passou => (NBColors.estouro, NBColors.estouro),
      TomAnel.guardado => (NBColors.reserva, NBColors.reserva),
    };
    // Duas linhas sempre reservadas (cabem três): os valores ficam alinhados na fileira.
    final alturaNome = MediaQuery.textScalerOf(context).scale(13) * (18 / 13) * 2;
    return Semantics(
      button: onTap != null,
      label: '$nome, ${a.legenda} ${brl(a.valor)}',
      excludeSemantics: true,
      onTap: onTap,
      onLongPress: onLongPress,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        borderRadius: BorderRadius.circular(NBRadius.cartao),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: NBSpacing.s, horizontal: 2),
          child: Column(children: [
            SizedBox.square(
              dimension: 76,
              child: Stack(fit: StackFit.expand, children: [
                Padding(
                  padding: const EdgeInsets.all(4),
                  child: CircularProgressIndicator(
                      value: a.fracao > 0 && a.fracao < 0.02 ? 0.02 : a.fracao, strokeWidth: 8, color: barra, backgroundColor: NBColors.afundado),
                ),
                Center(child: Text(_emoji(env), textScaler: TextScaler.noScaling, style: const TextStyle(fontSize: 25))),
              ]),
            ),
            const SizedBox(height: 6),
            ConstrainedBox(
              constraints: BoxConstraints(minHeight: alturaNome),
              child: Text(nome, style: NBText.rotulo, textAlign: TextAlign.center, maxLines: 3, overflow: TextOverflow.ellipsis),
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(brl(a.valor), style: NBText.corpo.copyWith(fontWeight: FontWeight.w700, color: a.tom == TomAnel.passou ? NBColors.estouro : NBColors.tinta)),
            ),
            Text(a.legenda, style: NBText.legenda.copyWith(color: texto), textAlign: TextAlign.center),
          ]),
        ),
      ),
    );
  }
}

/// Categoria fora do plano: ícone, nome e, se houver, o gasto do mês.
class LinhaDaCategoria extends StatelessWidget {
  const LinhaDaCategoria({super.key, required this.env, required this.legenda, this.valor, this.onTap, this.onLongPress});
  final Map<String, dynamic> env;
  final String legenda;
  final double? valor;
  final VoidCallback? onTap, onLongPress;

  @override
  Widget build(BuildContext context) {
    final gastou = valor != null, embaixo = MediaQuery.textScalerOf(context).scale(10) > 13;
    final preco = gastou ? Text(brl(valor!), style: NBText.corpo.copyWith(fontWeight: FontWeight.w700)) : null;
    return InkWell(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 14),
        child: Row(children: [
          Container(
            width: 42,
            height: 42,
            alignment: Alignment.center,
            decoration: BoxDecoration(shape: BoxShape.circle, color: gastou ? NBColors.ambarClaro : NBColors.afundado),
            child: Text(_emoji(env), textScaler: TextScaler.noScaling, style: const TextStyle(fontSize: 20)),
          ),
          const SizedBox(width: NBSpacing.m),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(nomeDaCategoria(env), style: NBText.corpo.copyWith(fontWeight: FontWeight.w700)),
              Text(legenda, style: NBText.legenda.copyWith(color: gastou ? NBColors.ambarTexto : NBColors.tintaSuave)),
              if (preco != null && embaixo) preco,
            ]),
          ),
          if (preco != null && !embaixo) ...[const SizedBox(width: NBSpacing.s), preco],
        ]),
      ),
    );
  }
}
