import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/mente_provider.dart';
import '../../ui/theme/nb_theme.dart';
import '../cuidar/pecas/tela_simples.dart';
import 'dias_mente.dart' show MostrarGrande;
import 'mente_screen.dart';

/// Quatro perguntas, respondidas com calma, para o dia difícil. [so] muda uma.
class PerguntasCombinado extends ConsumerStatefulWidget {
  const PerguntasCombinado({super.key, this.so});
  final int? so;

  @override
  ConsumerState<PerguntasCombinado> createState() => _PerguntasCombinadoState();
}

class _PerguntasCombinadoState extends ConsumerState<PerguntasCombinado> {
  late var _n = widget.so ?? 0;

  void _segue() {
    if (widget.so != null) return Navigator.pop(context);
    if (_n < combinado.length - 1) return setState(() => _n++);
    Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const MeuCombinado()));
  }

  @override
  Widget build(BuildContext context) {
    final q = combinado[_n], l = ref.watch(menteProvider).doCombinado(q.chave), uma = widget.so != null;
    return TelaSimples(uma ? 'Mudar o combinado' : 'Pergunta ${_n + 1} de ${combinado.length}',
        passo: uma ? null : (_n + 1, combinado.length),
        onVoltar: uma || _n == 0 ? null : () => setState(() => _n--),
        filhos: [
          FalaRabbit(q.titulo, mais: 'Nos dias difíceis é ruim ter que pensar. Por isso você responde agora, com calma. Depois eu só mostro o que você mesmo escolheu.'),
          Text('Pode marcar mais de uma.', style: apoio),
          const SizedBox(height: 8),
          for (final o in q.opcoes) Resposta(o, marcada: l.contains(o), onTap: () => ref.combinar(q.chave, l.contains(o) ? [for (final x in l) if (x != o) x] : [...l, o])),
          BotaoLargo(uma ? 'Guardar' : _n < combinado.length - 1 ? 'Continuar' : 'Ver meu combinado', tipo: TipoBotao.principal, onTap: _segue),
        ]);
  }
}

class MeuCombinado extends ConsumerWidget {
  const MeuCombinado({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final m = ref.watch(menteProvider);
    String texto(PerguntaCombinado q) => m.doCombinado(q.chave).isEmpty ? 'Ainda sem resposta.' : '${emFrase(m.doCombinado(q.chave))}.';
    return TelaSimples('Meu combinado', filhos: [
      const FalaRabbit('Em um dia difícil, eu mostro isto para você não precisar pensar.'),
      for (final (i, q) in combinado.indexed)
        CartaoCuidar(titulo: q.titulo, filhos: [
          Text(texto(q), style: NBText.corpo),
          LinkCuidar('Mudar', onTap: () => abrirTela(context, PerguntasCombinado(so: i))),
        ]),
      BotaoLargo('Mostrar para uma pessoa da casa', tipo: TipoBotao.principal, onTap: () => abrirTela(context, MostrarGrande('Meu combinado', [
            for (final q in combinado) if (m.doCombinado(q.chave).isNotEmpty) (q.titulo, texto(q)),
          ]))),
      const Nota('Só mostra se você tocar. O aplicativo nunca envia sozinho.'),
    ]);
  }
}
