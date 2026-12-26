import 'package:flutter/material.dart';
import '../../../core/cuidar/exercicio/adaptacao.dart';
import '../../../ui/theme/nb_theme.dart';
import '../jejum/hoje_jejum.dart' show BarraProgresso;
import '../pecas/linhas.dart';
import '../pecas/pecas.dart';

export '../jejum/hoje_jejum.dart' show BarraProgresso;

/// Opção em linha inteira, com um apoio embaixo. Sem [onTap], fica apagada.
class OpcaoTreino extends StatelessWidget {
  const OpcaoTreino(this.texto, {super.key, this.sub, this.marcada = false, required this.onTap});
  final String texto;
  final String? sub;
  final bool marcada;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Semantics(
          button: true,
          selected: marcada,
          enabled: onTap != null,
          child: Material(
            color: marcada ? NBColors.verdeClaro : onTap == null ? NBColors.afundado : NBColors.cartao,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(color: marcada ? NBColors.verde : NBColors.linha, width: marcada ? 2 : 1.5),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: onTap,
              child: Container(
                constraints: const BoxConstraints(minHeight: 56),
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, mainAxisSize: MainAxisSize.min, children: [
                  Text(texto, style: forte),
                  if (sub?.isNotEmpty == true) Text(sub!, style: apoio),
                ]),
              ),
            ),
          ),
        ),
      );
}

/// Opções lado a lado; com letra grande viram uma coluna.
class Escolhas extends StatelessWidget {
  const Escolhas(this.opcoes, {super.key, this.marcada, required this.onTap, this.colunas = 3});
  final Map<String, String> opcoes;
  final String? marcada;
  final ValueChanged<String> onTap;
  final int colunas;

  @override
  Widget build(BuildContext context) {
    final n = MediaQuery.textScalerOf(context).scale(1) > 1.25 ? 1 : colunas, l = opcoes.entries.toList();
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Column(children: [
        for (var i = 0; i < l.length; i += n)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: IntrinsicHeight(
              child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                for (var k = i; k < i + n; k++) ...[
                  if (k > i) const SizedBox(width: 8),
                  Expanded(child: k >= l.length ? const SizedBox.shrink() : Opcao(l[k].value, marcada: marcada == l[k].key, onTap: () => onTap(l[k].key))),
                ],
              ]),
            ),
          ),
      ]),
    );
  }
}

/// Dois botões lado a lado (ou um embaixo do outro, com letra grande).
class ParBotoes extends StatelessWidget {
  const ParBotoes(this.a, this.b, {super.key});
  final Widget a, b;

  @override
  Widget build(BuildContext context) => MediaQuery.textScalerOf(context).scale(1) > 1.25
      ? Column(children: [a, b])
      : Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: a), const SizedBox(width: 10), Expanded(child: b)]);
}

class ProgressoTreino extends StatelessWidget {
  const ProgressoTreino(this.texto, this.parte, {super.key, this.onVoltar});
  final String texto;
  final double parte;
  final VoidCallback? onVoltar;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(children: [
          if (onVoltar != null) ...[BotaoRedondo('volta', dica: 'Voltar', onTap: onVoltar), const SizedBox(width: 10)],
          Expanded(child: BarraProgresso(parte, NBColors.verde)),
          const SizedBox(width: 10),
          Flexible(child: Text(texto, style: apoio)),
        ]),
      );
}

/// Etiqueta pequena: verde, âmbar (mais leve) ou lavanda.
class Selo extends StatelessWidget {
  const Selo(this.texto, {super.key, this.tom = 0});
  final String texto;
  final int tom;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(color: const [NBColors.verdeClaro, NBColors.ambarClaro, NBColors.lavandaClara][tom], borderRadius: BorderRadius.circular(12)),
        child: Text(texto, style: NBText.rotulo.copyWith(fontSize: 13.5, color: const [NBColors.verdeProfundo, NBColors.ambarTexto, CorCuidar.lavandaTexto][tom])),
      );
}

/// Cada mudança com o motivo.
class ListaMudancas extends StatelessWidget {
  const ListaMudancas(this.itens, {super.key});
  final List<Mudanca> itens;

  @override
  Widget build(BuildContext context) => Column(children: [
        for (final (i, x) in itens.indexed) Linha(x.t, texto: x.q, traco: i > 0, selo: Selo(x.leve ? 'Aliviou' : 'Subiu', tom: x.leve ? 1 : 0)),
      ]);
}

/// Sempre à mão, embaixo do movimento.
class BotaoDor extends StatelessWidget {
  const BotaoDor(this.texto, {super.key, required this.onTap});
  final String texto;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 12),
        child: OutlinedButton(
          onPressed: onTap,
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(52), foregroundColor: NBColors.estouro, backgroundColor: NBColors.estouroClaro,
            side: BorderSide.none, shape: const StadiumBorder(),
          ),
          child: Text(texto),
        ),
      );
}
