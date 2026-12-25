import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/futuro/falas_simulacao.dart';
import '../../../core/futuro/futuro_base.dart' show CenarioFuturo;
import '../../../core/futuro/simulacao.dart';
import '../../../core/futuro/simulador.dart';
import '../../../core/futuro/sugestoes_custo.dart';
import '../../../core/providers/futuro_provider.dart';
import '../../../core/providers/metas_provider.dart';
import '../../../core/providers/simulacoes_provider.dart';
import '../../../ui/components/nb_components.dart';
import '../../../ui/theme/nb_theme.dart';
import '../../../ui/unicorn/time_fala.dart';
import '../../../ui/unicorn/unicorn.dart';
import '../../sheets/comum.dart';
import 'cartao_acoes.dart';
import 'cartao_caminhos.dart';
import 'cartao_como_fica.dart';
import 'cartao_custos.dart';
import 'pecas.dart';
import 'simulacao_acoes.dart';

/// Uma simulação: custos, diagnóstico, como fica no mês e o que fazer para
/// caber. A tela é a mesma para qualquer objetivo.
class SimulacaoScreen extends ConsumerWidget {
  const SimulacaoScreen({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(taxasCreditoProvider); // busca os juros antes de abrir um custo
    final sim = ref.watch(simuladorProvider).valueOrNull;
    final s = ref.watch(simulacoesProvider).valueOrNull?.where((x) => x.id == id).firstOrNull;
    final acoes = sim == null || s == null ? null : AcoesSimulacao(context, ref, sim, s);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Simulação'),
        actions: [if (acoes != null) TextButton(onPressed: acoes.editar, child: const Text('Editar'))],
      ),
      body: SafeArea(top: false, child: acoes == null ? const UnicornCarregando() : _Corpo(acoes)),
    );
  }
}

class _Corpo extends ConsumerWidget {
  const _Corpo(this.a);
  final AcoesSimulacao a;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sim = a.sim, s = a.s, c = sim.conta(s), v = sim.veredito(s), vazia = v == Veredito.faltaOrcar;
    final cenario = sim.cenario, orcado = cenario == CenarioFuturo.orcado, b = sim.base;
    // Meta apagada em Patrimônio: dá para criar de novo.
    final metas = ref.watch(metasProvider).valueOrNull;
    final temMeta = s.metaId != null && (metas == null || metas.any((m) => idMongo(m) == s.metaId));
    return PaginaFuturo(filhos: [
      CartaoNB(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${atalhoDe(s.tipo).emoji} ${s.nome}', style: NBText.secao),
          Text(
            '${c.total > 0 ? 'Em' : 'A partir de'} ${b.nome(sim.quando(s))}${s.jaTem > 0 ? '. Já guardado: ${brl(s.jaTem)}' : ''}',
            style: NBText.legenda,
          ),
        ]),
      ),
      _Diagnostico(sim: sim, s: s, v: v),
      TimeFala(key: PageStorageKey('fala-${s.id}'), falas: falasDaSimulacao(sim, s)),
      CartaoCustos(a),
      if (!vazia) ...[
        CartaoComoFica(sim: sim, s: s),
        CartaoAcoes(a),
        CartaoCaminhos(a),
        CartaoNB(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Quanto confiar', style: NBText.secao),
            Text(
              orcado
                  ? 'A conta supõe cumprir o ${b.origemDoOrcado}, ${brl(b.orcado)} nas categorias. Nos últimos 3 meses a média foi ${brl(b.media3Meses)}.'
                  : 'A conta supõe gastar ${brl(b.media3Meses)} nas categorias, a média de ${b.periodoDaMedia}.',
              style: NBText.legenda,
            ),
            TextButton(
              style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(48, 44)),
              onPressed: () => ref.read(cenarioFuturoProvider.notifier).state = orcado ? CenarioFuturo.media : CenarioFuturo.orcado,
              child: Text(orcado ? 'Ver gastando como nos últimos 3 meses' : 'Ver cumprindo o orçado'),
            ),
            Text('O dinheiro que está nas contas hoje não entra, porque ainda paga os próximos gastos.', style: NBText.legenda),
          ]),
        ),
        if (temMeta)
          Text('Esta simulação já virou meta. Ela está em Patrimônio.', textAlign: TextAlign.center, style: NBText.legenda)
        else if (a.cabeMeta)
          v.nivel == NivelVeredito.ok
              ? BotaoPrincipal(rotulo: 'Transformar em meta', onPressed: a.virarMeta)
              : BotaoSecundario(rotulo: 'Transformar em meta', onPressed: a.virarMeta),
      ],
      TextButton(
        onPressed: a.excluir,
        child: const Text('Excluir simulação', style: TextStyle(color: NBColors.estouro)),
      ),
    ]);
  }
}

class _Diagnostico extends StatelessWidget {
  const _Diagnostico({required this.sim, required this.s, required this.v});
  final Simulador sim;
  final Simulacao s;
  final Veredito v;

  @override
  Widget build(BuildContext context) {
    final (cor, fundo) = switch (v.nivel) {
      NivelVeredito.ok => (NBColors.verdeProfundo, NBColors.verdeClaro),
      NivelVeredito.quase => (NBColors.ambarTexto, NBColors.ambarClaro),
      NivelVeredito.nao => (NBColors.estouro, NBColors.estouroClaro),
    };
    final andou = v == Veredito.faltaOrcar ? null : sim.andou(s), d = sim.diagnostico(s);
    return CartaoNB(
      cor: fundo,
      borda: fundo,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Diagnóstico', style: NBText.corpo.copyWith(color: cor)),
        Text(v.rotulo, style: NBText.tituloTela.copyWith(color: cor)),
        if (andou != null) ...[
          const SizedBox(height: NBSpacing.s),
          BarraProgresso(fracao: andou / 100, cor: cor, altura: 10, trilho: NBColors.cartao),
          const SizedBox(height: NBSpacing.xs),
          Text(d.ok ? 'Caminho completo' : '$andou% do caminho. Faltam ${brl(d.extra)} por mês',
              style: NBText.legenda.copyWith(color: cor)),
        ],
      ]),
    );
  }
}
