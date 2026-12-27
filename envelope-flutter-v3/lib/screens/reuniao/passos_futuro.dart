import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/economia_provider.dart' show gastosDoMesProvider, mesDeHoje, metaGastoProvider;
import '../../core/providers/metas_provider.dart';
import '../../core/providers/reuniao_provider.dart';
import '../../core/providers/seu_dia_provider.dart' show sonhosProvider;
import '../../core/providers/treino_provider.dart';
import '../../ui/theme/nb_theme.dart';
import '../../ui/unicorn/unicorn.dart';
import '../cuidar/jejum/hoje_jejum.dart' show BarraProgresso;
import '../cuidar/pecas/tela_simples.dart';
import 'passos.dart';

/// Um descanso para a semana: {chave: (nome, quando, dia da semana)}.
const descansos = {
  'parque': ('Tarde no parque', 'Sábado, de graça', DateTime.saturday),
  'filme': ('Filme em casa com pipoca', 'Sexta à noite', DateTime.friday),
  'nada': ('Domingo sem compromisso', 'Descansar também é plano', DateTime.sunday),
};

class PassoMetas extends ConsumerWidget {
  const PassoMetas({super.key});

  Widget _meta(String nome, String texto, double parte) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [Text(nome, style: forte), const SizedBox(height: 6), BarraProgresso(parte, NBColors.verde), const SizedBox(height: 4), Text(texto, style: apoio)]),
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hoje = ref.watch(relogioReuniaoProvider), r = ref.watch(reuniaoProvider).valueOrNull ?? const Reuniao({}), casa = ref.watch(familiaCuidandoProvider).valueOrNull;
    final m = ref.watch(metaGastoProvider(mesDeHoje)).valueOrNull, g = m == null ? null : ref.watch(gastosDoMesProvider(m.mes)).where((g) => g.id == m.envelopeId).firstOrNull;
    final passados = r.anteriores(hoje), fez = passados.where((c) => c.como == 'fez').length;
    final daCasa = [
      if (m != null && g != null) _meta('${g.nome} até ${reais(m.alvo)}', '${reais(g.gasto)} até agora${g.gasto <= m.alvo ? '' : '. Passou ${reais(g.gasto - m.alvo)}'}', g.gasto / m.alvo),
      if (casa != null && casa.meta > 0) _meta('Cuidar do corpo ${casa.meta} vezes na semana', '${casa.somados} de ${casa.meta}${casa.somados >= casa.meta ? ': conseguimos' : ''}', casa.somados / casa.meta),
      if (passados.isNotEmpty) _meta('Cumprir os combinados', '$fez de ${passados.length}', fez / passados.length),
    ];
    final deCadaUm = [for (final c in passados) if (c.quem.isNotEmpty) c];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const GuiaFala(UnicornType.happy, 'Primeiro as metas da casa. Depois, o que cada um combinou.', humor: UnicornMood.focus),
      CartaoCuidar(titulo: 'Da família', filhos: [
        ...daCasa,
        if (daCasa.isEmpty) Text('Ainda não há meta da casa. No último passo, vocês podem combinar uma.', style: NBText.corpo),
      ]),
      if (deCadaUm.isNotEmpty)
        CartaoCuidar(titulo: 'De cada um', filhos: [for (final (i, c) in deCadaUm.indexed) Linha(c.texto, traco: i > 0, texto: '${r.nomeDe(c.quem)}. ${comoFoi[c.como] ?? 'Ainda sem resposta'}')]),
    ]);
  }
}

class PassoSonho extends ConsumerWidget {
  const PassoSonho({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lazer = ref.watch(conversaProvider).lazer, metas = ref.watch(metasProvider).valueOrNull ?? const [], sonhos = ref.watch(sonhosProvider).valueOrNull ?? const [];
    double n(Object? v) => (v as num?)?.toDouble() ?? 0;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const GuiaFala(UnicornType.sweet, 'Cuidar de tudo é para isto: viver bem juntos.', humor: UnicornMood.love),
      CartaoCuidar(titulo: 'Um descanso nesta semana', filhos: [
        Text('Escolham um, se quiserem. Nenhum custa caro.', style: apoio),
        const SizedBox(height: 10),
        for (final e in descansos.entries)
          Resposta(e.value.$1,
              texto: e.value.$2, marcada: lazer == e.key, onTap: () => ref.read(conversaProvider.notifier).update((c) => (passo: c.passo, evitar: c.evitar, lazer: c.lazer == e.key ? '' : e.key))),
      ]),
      for (final m in metas.take(2))
        if (n(m['valor_meta']) > 0)
          CartaoCuidar(titulo: '${m['nome'] ?? 'Objetivo'}', filhos: [
            BarraProgresso(n(m['valor_atual']) / n(m['valor_meta']), NBColors.verde),
            const SizedBox(height: 8),
            Text('${reais(n(m['valor_atual']))} de ${reais(n(m['valor_meta']))}', style: forte),
          ]),
      for (final s in sonhos.take(2)) CartaoCuidar(titulo: s.nome, filhos: [Text(s.passo.isEmpty ? 'Qual é o próximo passo pequeno?' : 'Próximo passo: ${s.passo}', style: NBText.corpo)]),
    ]);
  }
}
