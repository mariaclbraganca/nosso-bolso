import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/cuidar_provider.dart';
import '../../core/providers/guia_provider.dart';
import '../cuidar/pecas/campo_grande.dart';
import '../cuidar/pecas/tela_simples.dart';
import 'mestrado_tela.dart';

/// O bloco de estudo em partes pequenas, e onde a pessoa parou.
class PassoEstudo extends ConsumerStatefulWidget {
  const PassoEstudo(this.k, {super.key, this.leve = false});
  final String k;
  final bool leve;

  @override
  ConsumerState<PassoEstudo> createState() => _PassoEstudoState();
}

class _PassoEstudoState extends ConsumerState<PassoEstudo> {
  late final CuidarNotifier _c = ref.read(cuidarProvider.notifier);
  late String _guardado = Rotina(ref.read(estadoCuidarProvider).secao('rotina')).ondeParou(widget.k);
  late final _ctrl = TextEditingController(text: _guardado);

  Map<String, dynamic> _onde() => (_lido.read(estadoCuidarProvider).secao('rotina')['onde'] as Map?)?.cast<String, dynamic>() ?? const {};
  late final ProviderContainer _lido = ProviderScope.containerOf(context, listen: false);

  /// Sair da tela também guarda.
  void _guardar() {
    final t = _ctrl.text.trim(), k = widget.k, c = _c;
    if (t == _guardado) return;
    _guardado = t;
    Future.microtask(() => c.guardarSecao('rotina', {'onde': {..._onde(), k: t}}));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    (_c, _lido); // prontos antes de a tela sair
  }

  @override
  void dispose() {
    _guardar();
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final partes = estudos[widget.k]!.$3;
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (final (i, (min, t)) in (widget.leve ? [(15, partes[1].$2)] : partes).indexed) Linha(t, traco: i > 0, texto: '$min minutos'),
        const SizedBox(height: 10),
        Focus(onFocusChange: (f) => f ? null : _guardar(), child: CampoGrande(_ctrl, pergunta: 'Onde você parou?', exemplo: 'Uma frase basta. Eu mostro na próxima vez.', limite: 200, linhas: 2, foco: false)),
        if (widget.k == 'mes') BotaoLargo('Ver o próximo passo', onTap: () => abrirTela(context, const MestradoTela())),
      ]),
    );
  }
}
