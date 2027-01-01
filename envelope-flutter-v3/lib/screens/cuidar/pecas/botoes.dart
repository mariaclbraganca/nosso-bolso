import 'package:flutter/material.dart';
import '../../../ui/theme/nb_theme.dart';
import 'paleta.dart';
import 'pecas.dart';

enum TipoBotao { principal, cinza, contorno }

class BotaoLargo extends StatelessWidget {
  const BotaoLargo(this.texto, {super.key, required this.onTap, this.tipo = TipoBotao.contorno});
  final String texto;
  final VoidCallback? onTap;
  final TipoBotao tipo;

  @override
  Widget build(BuildContext context) {
    final p = tipo == TipoBotao.principal, c = tipo == TipoBotao.cinza, paleta = Paleta.de(context), cor = paleta.forte;
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: SizedBox(
        width: double.infinity,
        child: OutlinedButton(
          onPressed: onTap,
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(64, 54),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            backgroundColor: onTap == null ? paleta.parado : p ? cor : c ? CorCuidar.cinza : NBColors.cartao,
            foregroundColor: p ? Colors.white : c ? NBColors.tinta : cor,
            side: BorderSide(color: onTap == null ? paleta.parado : c ? CorCuidar.cinza : cor, width: 1.5),
            shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(28))),
          ),
          child: Text(texto, textAlign: TextAlign.center),
        ),
      ),
    );
  }
}

/// Botão de texto, centralizado.
class LinkCuidar extends StatelessWidget {
  const LinkCuidar(this.texto, {super.key, required this.onTap});
  final String texto;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Center(
      child: TextButton(onPressed: onTap, style: TextButton.styleFrom(minimumSize: const Size(48, 48)), child: Text(texto, textAlign: TextAlign.center)));
}

/// Opção que se marca com um toque.
class Opcao extends StatelessWidget {
  const Opcao(this.texto, {super.key, required this.marcada, required this.onTap});
  final String texto;
  final bool marcada;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cor = Paleta.de(context);
    return Semantics(
        button: true,
        selected: marcada,
        child: Material(
          color: marcada ? cor.clara : NBColors.cartao,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: marcada ? cor.forte : cor.linha, width: marcada ? 2 : 1.5),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 52),
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                  child: Text(texto, textAlign: TextAlign.center, style: NBText.rotulo.copyWith(fontSize: 15)),
                ),
              ),
            ),
          ),
        ),
      );
  }
}
