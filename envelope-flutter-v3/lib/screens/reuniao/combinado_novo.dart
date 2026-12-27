import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/reuniao_provider.dart';
import '../../core/providers/ref_firme.dart';
import '../../ui/unicorn/unicorn.dart';
import '../cuidar/alimentacao/entradas_comida.dart' show ouvirFrase;
import '../cuidar/pecas/campo_grande.dart';
import '../cuidar/pecas/tela_simples.dart';
import 'passos_combinados.dart';

/// Um combinado com as palavras da família, falado ou escrito.
class CombinadoNovo extends ConsumerStatefulWidget {
  const CombinadoNovo({super.key});

  @override
  ConsumerState<CombinadoNovo> createState() => _CombinadoNovoState();
}

class _CombinadoNovoState extends ConsumerState<CombinadoNovo> {
  final _ctrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _ctrl.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _falar() async {
    final f = await ouvirFrase(ref, 'Fale o combinado. Por exemplo: visitar a vovó no sábado');
    if (f != null && f.trim().isNotEmpty && mounted) _ctrl.text = '${f[0].toUpperCase()}${f.substring(1)}';
  }

  @override
  Widget build(BuildContext context) {
    final t = _ctrl.text.trim();
    return TelaSimples('Criar um combinado', filhos: [
      const GuiaFala(UnicornType.happy, 'Pequeno e claro é mais fácil de cumprir. O dia e quem cuida vocês escolhem depois.'),
      CampoGrande(_ctrl, pergunta: 'O que vocês combinaram?', exemplo: 'Visitar a vovó', limite: 120),
      BotaoLargo('Falar em vez de escrever', onTap: _falar),
      BotaoLargo('Guardar o combinado', tipo: TipoBotao.principal, onTap: t.isEmpty
          ? null
          : () {
              ref.firme.criarCombinado(t, proximo(DateTime.wednesday, ref.read(relogioReuniaoProvider)));
              Navigator.pop(context);
            }),
    ]);
  }
}
