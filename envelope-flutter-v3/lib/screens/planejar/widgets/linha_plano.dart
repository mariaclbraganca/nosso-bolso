import 'package:flutter/material.dart';
import '../../../core/utils/moeda.dart';
import '../../../ui/components/nb_components.dart';
import '../../../ui/theme/nb_theme.dart';

/// Linha do plano: nome, valor que se troca ali mesmo e ✕ para tirar do mês.
/// O valor é gravado ao sair do campo ou no "ok" do teclado.
class LinhaPlano extends StatefulWidget {
  const LinhaPlano({
    super.key,
    required this.nome,
    required this.valor,
    this.emoji,
    this.onValor,
    this.onTirar,
    this.aceitaZero = false,
    this.abaixo = const [],
  });
  final String nome;
  final String? emoji;
  final double valor;

  /// Null = valor fechado (conta já paga, receita já recebida).
  final ValueChanged<double>? onValor;
  final VoidCallback? onTirar;
  final bool aceitaZero;
  final List<Widget> abaixo;

  @override
  State<LinhaPlano> createState() => _LinhaPlanoState();
}

String textoDoValor(double v) => v <= 0 ? '' : brl(v).replaceFirst(RegExp(r'^R\$\s*'), '');

class _LinhaPlanoState extends State<LinhaPlano> {
  late final _ctrl = TextEditingController(text: textoDoValor(widget.valor));
  late final _foco = FocusNode()..addListener(_aoMudarFoco);

  @override
  void didUpdateWidget(LinhaPlano velho) {
    super.didUpdateWidget(velho);
    if (!_foco.hasFocus && velho.valor != widget.valor) _ctrl.text = textoDoValor(widget.valor);
  }

  @override
  void dispose() {
    _foco.dispose();
    _ctrl.dispose();
    super.dispose();
  }

  void _aoMudarFoco() {
    if (_foco.hasFocus) return;
    final v = parseMoeda(_ctrl.text);
    final mudou = (v - widget.valor).abs() > 0.004;
    if (mudou && (v > 0 || widget.aceitaZero)) {
      _ctrl.text = textoDoValor(v);
      widget.onValor?.call(v);
    } else {
      _ctrl.text = textoDoValor(widget.valor); // vazio não apaga: para tirar, use o ✕
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: NBSpacing.s),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            if (widget.emoji != null) ...[Text(widget.emoji!, style: const TextStyle(fontSize: 20)), const SizedBox(width: NBSpacing.s)],
            Expanded(child: Text(widget.nome, style: NBText.corpo.copyWith(fontWeight: FontWeight.w600))),
            const SizedBox(width: NBSpacing.s),
            if (widget.onValor == null)
              Text(brl(widget.valor), style: NBText.rotulo)
            else
              SizedBox(
                width: 136,
                child: Semantics(
                  label: 'Valor de ${widget.nome}',
                  child: TextField(
                    controller: _ctrl,
                    focusNode: _foco,
                    textAlign: TextAlign.end,
                    textInputAction: TextInputAction.done,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [ReaisInputFormatter()],
                    onTapOutside: (_) => _foco.unfocus(),
                    decoration: const InputDecoration(prefixText: 'R\$ ', hintText: '0,00', isDense: true, contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 12)),
                  ),
                ),
              ),
            if (widget.onTirar != null)
              IconButton(
                tooltip: 'Tirar ${widget.nome}',
                onPressed: widget.onTirar,
                icon: const Icon(Icons.close_rounded, size: 20, color: NBColors.tintaSuave),
              )
            else
              const SizedBox(width: 8),
          ]),
          ...widget.abaixo,
        ]),
      );
}

/// Etiquetas pequenas em linha ("Vence dia 10", "Boleto de Fulano").
class Etiquetas extends StatelessWidget {
  const Etiquetas(this.itens, {super.key});
  final List<SeloNB> itens;

  @override
  Widget build(BuildContext context) => itens.isEmpty
      ? const SizedBox.shrink()
      : Padding(padding: const EdgeInsets.only(top: 4), child: Wrap(spacing: 6, runSpacing: 4, children: itens));
}

SeloNB seloBom(String t) => SeloNB(t, cor: NBColors.verdeProfundo, fundo: NBColors.verdeClaro);
SeloNB seloAviso(String t) => SeloNB(t, cor: NBColors.ambarTexto, fundo: NBColors.ambarClaro);

/// Botão de texto discreto abaixo de um item ("Editar", "Já caiu").
class LinkPlano extends StatelessWidget {
  const LinkPlano(this.texto, this.onTap, {super.key});
  final String texto;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => TextButton(
        onPressed: onTap,
        style: TextButton.styleFrom(
          padding: const EdgeInsets.only(right: NBSpacing.l),
          minimumSize: const Size(0, 40),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        child: Text(texto, style: NBText.legenda.copyWith(color: NBColors.verde, fontWeight: FontWeight.w700)),
      );
}

/// Bloco do plano: título com total, explicação, itens e o botão de incluir.
class BlocoPlano extends StatelessWidget {
  const BlocoPlano({super.key, required this.titulo, this.total, this.legenda, required this.filhos, this.incluir, this.onIncluir});
  final String titulo;
  final double? total;
  final String? legenda;
  final List<Widget> filhos;
  final String? incluir;
  final VoidCallback? onIncluir;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: NBSpacing.m),
        child: CartaoNB(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Expanded(child: Text(titulo, style: NBText.secao)),
              if (total != null) Text(brl(total!), style: NBText.secao),
            ]),
            if (legenda != null) Padding(padding: const EdgeInsets.only(top: 2, bottom: 4), child: Text(legenda!, style: NBText.legenda)),
            ...filhos,
            if (incluir != null) ...[
              const SizedBox(height: NBSpacing.s),
              OutlinedButton.icon(onPressed: onIncluir, icon: const Icon(Icons.add_rounded, size: 18), label: Text(incluir!)),
            ],
          ]),
        ),
      );
}
