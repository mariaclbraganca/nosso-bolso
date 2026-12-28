import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/cuidar/exercicio/aulas_video.dart';
import '../../../core/cuidar/exercicio/escolha_treino.dart';
import '../../../core/cuidar/exercicio/protecao.dart';
import '../../../core/providers/treino_provider.dart';
import '../pecas/linhas.dart';
import '../pecas/pecas.dart';
import 'com_cuidado.dart';
import 'navegacao.dart';

/// Yoga com professora; some a aula que usa o que dói.
class AulasEmVideo extends ConsumerWidget {
  const AulasEmVideo(this.m, {super.key});
  final MeuTreino m;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trava = m.travaAula, fora = trava.isEmpty ? aulasVideo.where((a) => !m.leveParaHoje(a)).length : 0, cuidado = m.aulasComCuidado;
    void assistir(AulaVideo a) {
      ref.read(sugestaoProvider.notifier).state = Sugestao('yoga', a.tema, a.minutos, const [], aula: (id: a.id, titulo: a.titulo));
      ref.irTreino(TelaTreino.video);
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TituloTreino('Aulas em vídeo', onVoltar: ref.irHoje),
      FalaCuidar.sweet(trava.isNotEmpty ? trava : m.dia.comeuHaPouco ? avisoComeu : 'Quer companhia hoje? Escolhi aulas em português para quem está começando.'),
      for (final t in temasAula.entries)
        if (m.aulasDe(t.key) case final l when l.isNotEmpty)
          CartaoCuidar(titulo: t.value, filhos: [
            for (final (i, a) in l.indexed)
              Linha(a.titulo,
                  texto: '${a.professora}, ${a.minutos} min${(m.gostos[a.id] ?? 0) > 0 ? '. Você gostou desta' : ''}${a.minutos <= m.ad.dur + 3 ? '' : '. Para um dia com mais tempo'}',
                  traco: i > 0,
                  fim: const Text('Assistir'),
                  onTap: () => assistir(a)),
          ]),
      if (cuidado.isNotEmpty)
        CartaoCuidar(titulo: 'Usam partes que doem em você', filhos: [
          Text('Você pode fazer com cuidado, ou me dizer que a dor passou.', style: apoio),
          for (final a in cuidado)
            Linha(a.titulo, texto: '${a.professora}, ${a.minutos} min. Usa: ${nomesDasPartes(m.dorNaAula(a))}', fim: const Text('Escolher'), onTap: () async {
              if (await perguntarDaDor(context, ref, m, a.titulo, m.dorNaAula(a)) && context.mounted) assistir(a);
            }),
        ]),
      if (fora > 0)
        Text(
          '$fora ${fora == 1 ? 'aula ficou' : 'aulas ficaram'} de fora porque hoje é dia de algo mais leve.',
          style: apoio,
        ),
    ]);
  }
}
