import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/cuidar/horarios.dart';
import '../../core/providers/reuniao_provider.dart';
import '../../ui/theme/nb_theme.dart';
import '../../ui/unicorn/unicorn.dart';
import '../cuidar/pecas/tela_simples.dart';
import '../sheets/comum.dart' show avisar;
import 'combinado_novo.dart';
import 'passos.dart';
import 'passos_futuro.dart' show descansos;

extension AcoesCombinado on WidgetRef {
  Future<bool> guardarCombinado(Combinado c) => tentar(() => read(reuniaoProvider.notifier).guardar(c));

  Future<void> criarCombinado(String texto, DateTime dia) async {
    final agora = read(relogioReuniaoProvider), c = Combinado(chave: 'comb-${DateTime.now().microsecondsSinceEpoch}', texto: texto, dia: dia, em: soDia(agora)), n = read(reuniaoProvider.notifier);
    if (await guardarCombinado(c)) avisar('Combinado adicionado.', desfazer: () => tentar(() => n.tirar(c)));
  }

  Future<void> tirarCombinado(Combinado c) async {
    final n = read(reuniaoProvider.notifier);
    if (await tentar(() => n.tirar(c))) avisar('Combinado tirado.', desfazer: () => tentar(() => n.guardar(c)));
  }
}

/// O que foi bom na semana e como foram os combinados do domingo passado.
class PassoCerto extends ConsumerWidget {
  const PassoCerto({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = ref.watch(reuniaoProvider).valueOrNull ?? const Reuniao({}), bons = oQueDeuCerto(ref.watch(dinheiroDaSemanaProvider)?.d, r);
    final antes = r.anteriores(ref.watch(relogioReuniaoProvider));
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      GuiaFala(UnicornType.sweet, bons.isEmpty ? 'Antes de tudo: cada um conta em voz alta uma coisa boa da semana.' : 'Antes de tudo, o que foi bom nesta semana.', humor: UnicornMood.love),
      if (bons.isNotEmpty) CartaoCuidar(filhos: [for (final (i, b) in bons.indexed) Linha(b.texto, traco: i > 0, inicio: Quadro(b.icone))]),
      if (antes.isNotEmpty)
        CartaoCuidar(titulo: 'Combinados da última reunião', filhos: [
          for (final (i, c) in antes.indexed) ...[
            if (i > 0) const Divider(height: 28),
            Text(c.texto, style: forte),
            Text(r.nomeDe(c.quem), style: apoio),
            Fichas(comoFoi, marcadas: [if (c.como != null) c.como!], onTap: (k) => ref.guardarCombinado(c.com(como: () => c.como == k ? null : k))),
            if (c.como == 'nao') Padding(padding: const EdgeInsets.only(top: 8), child: Text('Tudo bem. No fim da reunião, vocês podem combinar de novo ou deixar para lá.', style: apoio)),
          ],
        ]),
    ]);
  }
}

/// Até três combinados, cada um com um nome e um dia.
class PassoCombina extends ConsumerWidget {
  const PassoCombina({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hoje = ref.watch(relogioReuniaoProvider), r = ref.watch(reuniaoProvider).valueOrNull ?? const Reuniao({});
    if (!r.lida) return const SemServidor();
    final s = ref.watch(dinheiroDaSemanaProvider), c = ref.watch(conversaProvider), novos = r.novos(hoje), cheio = novos.length >= maximoDeCombinados, l = descansos[c.lazer];
    final ideias = ideiasDeCombinado(s?.d, r, hoje,
        reais: reais,
        evitar: [for (final a in s?.d.acima ?? const []) if (c.evitar[a.compra.id] == true) s!.nomeDe(a.compra)],
        lazer: l == null || c.lazer == 'nada' ? null : (texto: l.$1, dia: l.$3));
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      GuiaFala(UnicornType.happy, cheio ? 'Três já está ótimo. Pouca coisa é mais fácil de cumprir.' : 'Escolham até três. Cada um com um nome e um dia.', humor: cheio ? UnicornMood.celebrate : UnicornMood.wave),
      for (final x in novos)
        CartaoCuidar(titulo: x.texto, filhos: [
          Text('Quem cuida?', style: forte),
          Fichas({'': 'Todos juntos', for (final m in r.moradores.keys) m: r.nomeDe(m)}, marcadas: [x.quem], onTap: (q) => ref.guardarCombinado(x.com(quem: q))),
          const SizedBox(height: 12),
          Text('Que dia?', style: forte),
          Fichas({for (var i = 0; i < 7; i++) if (somaDias(soDia(hoje), i) case final d) chaveDia(d): i == 0 ? 'Hoje' : i == 1 ? 'Amanhã' : nomeDoDia(d)},
              marcadas: [chaveDia(x.dia)], onTap: (d) => ref.guardarCombinado(x.com(dia: DateTime.parse(d)))),
          LinkCuidar('Tirar este combinado', onTap: () => ref.tirarCombinado(x)),
        ]),
      if (!cheio)
        CartaoCuidar(titulo: 'Ideias a partir do que vocês viram', filhos: [
          for (final i in ideias.take(5)) Resposta(i.texto, texto: diaFalado(i.dia, hoje), onTap: () => ref.criarCombinado(i.texto, i.dia)),
          BotaoLargo('Falar ou escrever outro', onTap: () => abrirTela(context, const CombinadoNovo())),
        ]),
    ]);
  }
}

class FimDaReuniao extends ConsumerWidget {
  const FimDaReuniao({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hoje = ref.watch(relogioReuniaoProvider), r = ref.watch(reuniaoProvider).valueOrNull ?? const Reuniao({}), novos = r.novos(hoje);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const GuiaFala(UnicornType.sweet, 'Vocês cuidaram da casa juntos. Agora é só aproveitar o resto do dia.', humor: UnicornMood.celebrate),
      CartaoCuidar(titulo: 'O que ficou combinado', filhos: [
        for (final (i, c) in novos.indexed) Linha(c.texto, traco: i > 0, texto: '${r.nomeDe(c.quem)}, ${diaFalado(c.dia, hoje).toLowerCase()}'),
        if (novos.isEmpty) Text('Nada novo nesta semana. Também pode ser assim.', style: NBText.corpo),
        if (novos.isNotEmpty) Text('Eu lembro cada combinado uma vez, no dia dele. Na próxima vez, a reunião começa por aqui.', style: apoio),
      ]),
    ]);
  }
}
