import 'package:flutter/material.dart';
import '../../../ui/components/nb_components.dart';
import '../../../ui/theme/nb_theme.dart';

Color corDoValor(double v) => v < -0.004 ? NBColors.estouro : NBColors.verde;

/// Rolagem padrão do Futuro (Column: nada é descartado ao rolar).
class PaginaFuturo extends StatelessWidget {
  const PaginaFuturo({super.key, required this.filhos, this.onAtualizar});
  final List<Widget> filhos;
  final Future<void> Function()? onAtualizar;

  @override
  Widget build(BuildContext context) {
    final lista = SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(NBSpacing.margemTela, 4, NBSpacing.margemTela, NBSpacing.x4),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (final (i, f) in filhos.indexed) ...[if (i > 0) const SizedBox(height: NBSpacing.m), f],
      ]),
    );
    return onAtualizar == null ? lista : RefreshIndicator(onRefresh: onAtualizar!, child: lista);
  }
}

/// Título à esquerda e valor à direita.
class TituloValor extends StatelessWidget {
  const TituloValor(this.titulo, this.valor, {super.key, this.menor = false, this.estiloValor});
  final String titulo;
  final String valor;
  final bool menor;
  final TextStyle? estiloValor;

  @override
  Widget build(BuildContext context) {
    final forte = NBText.corpo.copyWith(fontWeight: FontWeight.w700);
    // Sem espaço para os dois, o valor desce para a linha de baixo.
    return SizedBox(
      width: double.infinity,
      child: Wrap(alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center, spacing: NBSpacing.s, children: [
        Text(titulo, style: menor ? forte : NBText.secao),
        Text(valor, style: estiloValor ?? forte),
      ]),
    );
  }
}

/// Linha de lista: nome, detalhe e valor (ou outro fim).
class LinhaFuturoItem extends StatelessWidget {
  const LinhaFuturoItem({super.key, required this.nome, this.detalhe, this.valor, this.cor, this.fim, this.onTap});
  final String nome;
  final String? detalhe;
  final String? valor;
  final Color? cor;
  final Widget? fim;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: onTap == null ? 40 : NBSpacing.alvoToque),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(nome, style: NBText.corpo),
                  if (detalhe != null && detalhe!.isNotEmpty) Text(detalhe!, style: NBText.legenda),
                ]),
              ),
              const SizedBox(width: NBSpacing.m),
              if (fim != null)
                ConstrainedBox(constraints: const BoxConstraints(maxWidth: 140), child: fim)
              else
                Text(valor ?? '', style: NBText.corpo.copyWith(fontWeight: FontWeight.w700, color: cor)),
            ]),
          ),
        ),
      );
}

/// Cartão com título, explicação e linhas separadas por um fio.
class CartaoLista extends StatelessWidget {
  const CartaoLista({super.key, required this.titulo, this.valor, this.explicacao, this.linhas = const [], this.vazio, this.fim = const []});
  final String titulo;
  final String? valor;
  final String? explicacao;
  final List<Widget> linhas;
  final String? vazio;
  final List<Widget> fim;

  @override
  Widget build(BuildContext context) => CartaoNB(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (valor == null) Text(titulo, style: NBText.secao) else TituloValor(titulo, valor!),
          if (explicacao != null) Padding(padding: const EdgeInsets.only(top: 2), child: Text(explicacao!, style: NBText.legenda)),
          if (linhas.isNotEmpty) const SizedBox(height: NBSpacing.s),
          for (final (i, l) in linhas.indexed) ...[if (i > 0) const Divider(), l],
          if (linhas.isEmpty && vazio != null)
            Padding(padding: const EdgeInsets.only(top: NBSpacing.s), child: Text(vazio!, style: NBText.legenda)),
          ...fim,
        ]),
      );
}
