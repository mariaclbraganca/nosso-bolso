import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/cuidar_provider.dart';
import '../../core/providers/guia_provider.dart';
import '../../ui/theme/nb_theme.dart';
import '../../ui/unicorn/unicorn.dart';
import '../cuidar/pecas/tela_simples.dart';
import '../sheets/comum.dart' show avisar;

/// O caminho até a inscrição, com um passo grande por vez.
class MestradoTela extends ConsumerWidget {
  const MestradoTela({super.key});

  void _marcar(WidgetRef ref, Set<String> feitos, String k) {
    final c = ref.read(cuidarProvider.notifier), antes = feitos.toList(), tinha = feitos.contains(k);
    c.guardarSecao('rotina', {'mestrado': tinha ? ([...antes]..remove(k)) : [...antes, k]});
    avisar(tinha ? 'Voltou para a lista.' : 'Mais um passo feito.', desfazer: () => c.guardarSecao('rotina', {'mestrado': antes}));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = Rotina(ref.watch(estadoCuidarProvider).secao('rotina')), f = r.passosDoMestrado, p = caminhoDoMestrado.where((x) => !f.contains(x.$1)).firstOrNull;
    return TelaSimples('Caminho até o mestrado', filhos: [
      GuiaFala(UnicornType.happy, p == null ? 'Você se inscreveu! Que orgulho.' : 'Olhe só para o próximo passo. O resto espera.',
          humor: p == null ? UnicornMood.celebrate : UnicornMood.focus, mais: 'Os primeiros passos não dependem do edital. Quem já está com tudo pronto não corre quando ele sai.'),
      if (p != null)
        CartaoCuidar(cor: NBColors.verdeClaro, filhos: [
          Text('Próximo passo', style: apoio),
          Text(p.$2, style: grande),
          const SizedBox(height: 4),
          Text(p.$3, style: NBText.corpo),
          BotaoLargo('Já fiz este', tipo: TipoBotao.principal, onTap: () => _marcar(ref, f, p.$1)),
        ]),
      PontosDePasso(f.length, caminhoDoMestrado.length),
      if (r.datas.isNotEmpty)
        CartaoCuidar(titulo: 'Datas para guardar', filhos: [for (final (i, d) in r.datas.indexed) Linha('${d.quando}: ${d.nome}', traco: i > 0, texto: d.texto)]),
      CartaoCuidar(titulo: 'Todos os passos', filhos: [
        for (final x in caminhoDoMestrado) Opcao(x.$2, marcada: f.contains(x.$1), onTap: () => _marcar(ref, f, x.$1)),
      ]),
      CartaoCuidar(titulo: 'O que é aluno especial?', cor: NBColors.lavandaClara, filhos: [
        Text('Você faz uma matéria do mestrado antes de entrar nele. Depois, ela pode ser aproveitada, se o programa aceitar. Para virar aluno do mestrado, ainda é preciso passar na seleção regular.', style: NBText.corpo),
      ]),
      const Nota('Cada universidade tem as suas regras. O edital novo sempre vale mais do que esta lista.'),
    ]);
  }
}
