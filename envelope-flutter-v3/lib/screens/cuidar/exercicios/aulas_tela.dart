import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/cuidar/exercicio/aulas_video.dart';
import '../../../core/cuidar/exercicio/escolha_treino.dart';
import '../../../core/providers/treino_provider.dart';
import '../pecas/linhas.dart';
import '../pecas/pecas.dart';
import 'navegacao.dart';

/// Yoga com professora; some a aula que usa o que dói.
class AulasEmVideo extends ConsumerWidget {
  const AulasEmVideo(this.m, {super.key});
  final MeuTreino m;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trava = m.travaAula, fora = trava.isEmpty ? aulasVideo.where((a) => !m.podeAula(a)).length : 0;
    final dor = m.perfil.dores.isNotEmpty || m.dia.dorHoje.isNotEmpty;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TituloTreino('Aulas em vídeo', onVoltar: ref.irHoje),
      FalaCuidar.sweet(trava.isNotEmpty ? trava : 'Quer companhia hoje? Escolhi aulas em português para quem está começando.'),
      for (final t in temasAula.entries)
        if (m.aulasDe(t.key) case final l when l.isNotEmpty)
          CartaoCuidar(titulo: t.value, filhos: [
            for (final (i, a) in l.indexed)
              Linha(a.titulo,
                  texto: '${a.professora}, ${a.minutos} min${(m.gostos[a.id] ?? 0) > 0 ? '. Você gostou desta' : ''}${a.minutos <= m.ad.dur + 3 ? '' : '. Para um dia com mais tempo'}',
                  traco: i > 0,
                  fim: const Text('Assistir'),
                  onTap: () {
                    ref.read(sugestaoProvider.notifier).state = Sugestao('yoga', a.tema, a.minutos, const [], aula: (id: a.id, titulo: a.titulo));
                    ref.irTreino(TelaTreino.video);
                  }),
          ]),
      if (fora > 0)
        Text(
          '$fora ${fora == 1 ? 'aula ficou' : 'aulas ficaram'} de fora ${dor ? 'para proteger o que dói' : 'porque hoje é dia de algo mais leve'}. No treino guiado eu troco o movimento por você; dentro de uma aula, não consigo.',
          style: apoio,
        ),
    ]);
  }
}
