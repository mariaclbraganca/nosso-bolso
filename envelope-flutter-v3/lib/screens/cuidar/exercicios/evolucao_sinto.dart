import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/cuidar/exercicio/evolucao.dart';
import '../../../core/cuidar/exercicio/perguntas.dart';
import '../../../core/providers/treino_provider.dart';
import '../../../ui/unicorn/unicorn.dart';
import '../pecas/linhas.dart';
import '../pecas/pecas.dart';
import 'entrevista.dart' show CartaoAjuda;
import 'pecas_treino.dart';

class EvolucaoSinto extends ConsumerWidget {
  const EvolucaoSinto(this.m, {super.key});
  final MeuTreino m;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = m.retratos, z = l.length > 1 ? l.last : null;
    int? em(List<int?> x, int i) => i < x.length ? x[i] : null;
    final comeco = l.isEmpty ? m.perfil.mente : l.first.mente;
    bool melhor(int i) => z != null && em(comeco, i) != null && em(z.mente, i) != null && em(z.mente, i)! < em(comeco, i)!;
    final n = [for (var i = 0; i < perguntasMente.length; i++) if (melhor(i)) i].length;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      FalaCuidar.sweet(
        z == null
            ? 'Daqui a um mês a gente compara com hoje.'
            : n > 0
                ? '${n == 1 ? 'Uma coisa melhorou' : '$n coisas melhoraram'} por dentro. Isso conta tanto quanto a força.'
                : 'Ainda não mudou muito. Estou com você, sem pressa.',
        humor: n > 0 ? UnicornMood.celebrate : UnicornMood.love,
      ),
      CartaoCuidar(titulo: 'Por dentro', filhos: [
        for (final (i, (nome, r)) in perguntasMente.indexed)
          Linha(nome,
              traco: i > 0,
              texto: '${em(comeco, i) == null ? 'Sem resposta no começo' : 'Começo: ${r[em(comeco, i)!]}'}${z != null && em(z.mente, i) != null ? '\nSemana ${z.semana}: ${r[em(z.mente, i)!]}' : ''}',
              selo: melhor(i) ? const Selo('Melhorou') : null),
      ]),
      if (z != null && z.dia.isNotEmpty)
        CartaoCuidar(titulo: 'No dia a dia', filhos: [
          for (final e in sinaisDoDia.entries)
            if (z.dia[e.key] != null) Linha(e.value, fim: Text(respostasSinais[z.dia[e.key]!], style: forte)),
          Text('Comparado ao mês anterior.', style: apoio),
        ]),
      if (m.perfil.peso >= 2.3) const CartaoAjuda('Se estiver pesado, conversar com um profissional ajuda. CVV, ligue 188, de graça, 24 horas.'),
    ]);
  }
}
