import 'package:flutter/material.dart';
import '../../../ui/theme/nb_theme.dart';
import 'icone.dart';
import 'paleta.dart';

export 'blocos.dart';

TextStyle get apoio => NBText.legenda.copyWith(fontSize: 14.5, height: 1.35);
TextStyle get forte => NBText.rotulo.copyWith(fontSize: 16, height: 1.3);
TextStyle get grande => NBText.secao.copyWith(fontSize: 19, height: 1.3);

/// Quadradinho com ícone, à esquerda das linhas.
class Quadro extends StatelessWidget {
  const Quadro(this.icone, {super.key, this.vazio = false});
  final String icone;
  final bool vazio;

  @override
  Widget build(BuildContext context) => Container(
        width: 46,
        height: 46,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: vazio ? NBColors.afundado : NBColors.verdeClaro, borderRadius: BorderRadius.circular(14)),
        child: Icone(icone, cor: vazio ? NBColors.tintaSuave : NBColors.verdeProfundo),
      );
}

/// Linha com título, apoio e algo nas pontas; o toque é opcional.
class Linha extends StatelessWidget {
  const Linha(this.titulo, {super.key, this.texto, this.inicio, this.fim, this.selo, this.onTap, this.traco = true});
  final String titulo;
  final String? texto;
  final Widget? inicio, fim;

  /// Etiqueta curta: ao lado, ou embaixo quando a letra do celular é grande.
  final Widget? selo;
  final VoidCallback? onTap;
  final bool traco;

  @override
  Widget build(BuildContext context) {
    final embaixo = selo != null && MediaQuery.textScalerOf(context).scale(10) > 12.5, fim = embaixo ? this.fim : selo ?? this.fim;
    return DecoratedBox(
        decoration: BoxDecoration(border: traco ? Border(top: BorderSide(color: Paleta.de(context).linha)) : null),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(children: [
              if (inicio != null) ...[inicio!, const SizedBox(width: 12)],
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(titulo, style: forte),
                  if (texto?.isNotEmpty == true) Text(texto!, style: apoio),
                  if (embaixo) Padding(padding: const EdgeInsets.only(top: 4), child: selo),
                ]),
              ),
              if (fim != null) ...[const SizedBox(width: 8), fim],
            ]),
          ),
        ),
      );
  }
}

/// Cartão branco que abre outra tela.
class Atalho extends StatelessWidget {
  const Atalho(this.icone, this.titulo, this.texto, {super.key, required this.onTap});
  final String icone, titulo, texto;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: NBSpacing.m),
        child: Material(
          color: NBColors.cartao,
          borderRadius: BorderRadius.circular(20),
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
              child: Linha(titulo, texto: texto, traco: false, inicio: Quadro(icone), fim: const Icone('vai', cor: NBColors.tintaSuave)),
            ),
          ),
        ),
      );
}

/// Várias escolhas em pílulas, que quebram de linha.
class Fichas extends StatelessWidget {
  const Fichas(this.opcoes, {super.key, required this.marcadas, required this.onTap});
  final Map<String, String> opcoes;
  final Iterable<String> marcadas;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Wrap(spacing: 8, runSpacing: 8, children: [
          for (final e in opcoes.entries) Ficha(e.value, marcada: marcadas.contains(e.key), onTap: () => onTap(e.key)),
        ]),
      );
}

class Ficha extends StatelessWidget {
  const Ficha(this.texto, {super.key, this.marcada = false, this.onTap});
  final String texto;
  final bool marcada;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: onTap != null,
        selected: onTap == null ? null : marcada,
        child: Material(
          color: marcada ? NBColors.verde : NBColors.cartao,
          shape: StadiumBorder(side: BorderSide(color: marcada ? NBColors.verde : NBColors.linha, width: 1.5)),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 46),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                child: Align(widthFactor: 1, heightFactor: 1, child: Text(texto, style: NBText.rotulo.copyWith(fontSize: 15, color: marcada ? Colors.white : NBColors.tinta))),
              ),
            ),
          ),
        ),
      );
}
