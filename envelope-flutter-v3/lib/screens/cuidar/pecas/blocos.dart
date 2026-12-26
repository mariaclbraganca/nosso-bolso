import 'package:flutter/material.dart';
import '../../../ui/theme/nb_theme.dart';
import 'icone.dart';
import 'linhas.dart';
import 'pecas.dart';

/// Lista de frases com marcador.
class Pontos extends StatelessWidget {
  const Pontos(this.itens, {super.key, this.numerados = false});
  final List<String> itens;
  final bool numerados;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (final (i, t) in itens.indexed)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SizedBox(width: 24, child: Text(numerados ? '${i + 1}.' : '•', style: NBText.corpo)),
              Expanded(child: Text(t, style: NBText.corpo)),
            ]),
          ),
      ]);
}

/// Caixa de destaque dentro de um cartão.
class Destaque extends StatelessWidget {
  const Destaque(this.titulo, {super.key, required this.filho, this.cor = CorCuidar.neutro});
  final String titulo;
  final Widget filho;
  final Color cor;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(top: 10),
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        decoration: BoxDecoration(color: cor, borderRadius: BorderRadius.circular(14)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(titulo, style: forte), const SizedBox(height: 2), filho]),
      );
}

/// Três ou mais botões grandes com ícone.
class BotoesIcone extends StatelessWidget {
  const BotoesIcone(this.itens, {super.key});
  final List<(String icone, String nome, VoidCallback toque)> itens;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: NBSpacing.m),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (final (i, (icone, nome, toque)) in itens.indexed) ...[
            if (i > 0) const SizedBox(width: 8),
            Expanded(
              child: Material(
                color: NBColors.cartao,
                borderRadius: BorderRadius.circular(18),
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: toque,
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 88),
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Icone(icone, cor: NBColors.verde),
                      const SizedBox(height: 6),
                      FittedBox(fit: BoxFit.scaleDown, child: Text(nome, style: NBText.rotulo.copyWith(fontSize: 15))),
                    ]),
                  ),
                ),
              ),
            ),
          ],
        ]),
      );
}

class Chave extends StatelessWidget {
  const Chave(this.titulo, this.texto, {super.key, required this.ligada, required this.onMudou});
  final String titulo, texto;
  final bool ligada;
  final ValueChanged<bool> onMudou;

  @override
  Widget build(BuildContext context) => SwitchListTile(
        contentPadding: EdgeInsets.zero,
        value: ligada,
        onChanged: onMudou,
        title: Text(titulo, style: forte),
        subtitle: texto.isEmpty ? null : Text(texto, style: apoio),
      );
}
