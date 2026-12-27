import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/providers/plano_alimentar_provider.dart';

/// Resposta escrita. Sair da tela também guarda.
class TextoPlano extends ConsumerStatefulWidget {
  const TextoPlano(this.inicial, {super.key, required this.chave, required this.titulo});
  final String inicial, chave, titulo;

  @override
  ConsumerState<TextoPlano> createState() => TextoPlanoState();
}

class TextoPlanoState extends ConsumerState<TextoPlano> {
  late final _t = TextEditingController(text: widget.inicial);
  late final GuardaPlano _g;
  late String _guardado = widget.inicial;

  @override
  void initState() {
    super.initState();
    _g = ref.read(guardaPlanoProvider);
  }

  void guardar() {
    final t = _t.text.trim();
    if (t == _guardado) return;
    _guardado = t;
    _g.responder(widget.chave, t.isEmpty ? null : t);
  }

  @override
  void dispose() {
    final t = _t.text.trim(), antes = _guardado, g = _g, k = widget.chave;
    // A tela está saindo: guarda logo depois, fora da montagem.
    if (t != antes) Future.microtask(() => g.responder(k, t.isEmpty ? null : t));
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TextField(
        controller: _t,
        minLines: 3,
        maxLines: 6,
        maxLength: 600,
        textCapitalization: TextCapitalization.sentences,
        scrollPadding: const EdgeInsets.fromLTRB(20, 160, 20, 120),
        decoration: InputDecoration(helperText: widget.titulo, helperMaxLines: 3, hintText: 'Escreva aqui', filled: true),
      );
}
