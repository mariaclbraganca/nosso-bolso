import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/futuro/falas_simulacao.dart';
import '../../../core/futuro/simulacao.dart';
import '../../../core/futuro/simulador.dart';
import '../../../core/futuro/sugestoes_custo.dart';
import '../../../core/providers/simulacoes_provider.dart';
import '../../../ui/components/nb_components.dart';
import '../../../ui/theme/nb_theme.dart';
import '../../../ui/unicorn/time_fala.dart';
import 'pecas.dart';
import 'sheet_simulacao.dart';
import 'simulacao_screen.dart';

/// Lista das simulações e os atalhos para começar uma nova.
class SimulacoesTab extends ConsumerWidget {
  const SimulacoesTab({super.key, required this.sim});
  final Simulador sim;

  void _abrir(BuildContext context, String id) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => SimulacaoScreen(id: id)));

  Future<void> _nova(BuildContext context, WidgetRef ref, AtalhoSimulacao a) async {
    final modelo = Simulacao(
        id: novoId(), tipo: a.tipo, nome: a.nomeLivre ? '' : a.nome, quando: sim.base.mes(6), dias: a.dias);
    final nova = await abrirSheet<Simulacao>(context, SheetSimulacao(sim: sim, simulacao: modelo, nova: true));
    if (nova == null) return;
    await ref.read(simulacoesProvider.notifier).salvar(nova);
    if (context.mounted) _abrir(context, nova.id);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lista = ref.watch(simulacoesProvider).valueOrNull ?? const <Simulacao>[];
    return PaginaFuturo(filhos: [
      TimeFala(key: const PageStorageKey('fala-simulacoes'), falas: falasDaListaDeSimulacoes),
      CartaoNB(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('O que vocês querem realizar?', style: NBText.secao),
          Text('Pode ser qualquer coisa. Monte os custos e o app diz se cabe, o que falta e o que fazer.', style: NBText.legenda),
          const SizedBox(height: NBSpacing.m),
          for (var i = 0; i < atalhos.length; i += 2)
            Padding(
              padding: EdgeInsets.only(top: i == 0 ? 0 : NBSpacing.s),
              child: IntrinsicHeight(
                child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  for (final a in atalhos.skip(i).take(2)) ...[
                    if (a != atalhos[i]) const SizedBox(width: NBSpacing.s),
                    Expanded(child: _Atalho(atalho: a, onTap: () => _nova(context, ref, a))),
                  ],
                ]),
              ),
            ),
        ]),
      ),
      CartaoLista(
        titulo: 'Suas simulações',
        vazio: 'Nenhuma ainda. Escolham um objetivo acima para começar.',
        explicacao: lista.isEmpty ? null : 'Ficam guardadas neste celular.',
        linhas: [
          for (final s in lista)
            LinhaFuturoItem(
              nome: '${atalhoDe(s.tipo).emoji} ${s.nome}',
              detalhe: resumoDaSimulacao(sim, s),
              fim: SeloVeredito(sim.veredito(s)),
              onTap: () => _abrir(context, s.id),
            ),
        ],
      ),
    ]);
  }
}

/// "R$ 4.565,00 + R$ 80,00 por mês, em dezembro".
String resumoDaSimulacao(Simulador sim, Simulacao s) {
  final c = sim.conta(s), custos = [if (c.total > 0) brl(c.total), if (c.mensalNovo > 0) '${brl(c.mensalNovo)} por mês'].join(' + ');
  return '${custos.isEmpty ? '' : '$custos, '}${c.total > 0 ? 'em' : 'a partir de'} ${sim.base.nome(sim.quando(s))}';
}

class SeloVeredito extends StatelessWidget {
  const SeloVeredito(this.veredito, {super.key});
  final Veredito veredito;

  @override
  Widget build(BuildContext context) => switch (veredito.nivel) {
        NivelVeredito.ok => SeloNB(veredito.rotulo, cor: NBColors.verdeProfundo, fundo: NBColors.verdeClaro),
        NivelVeredito.quase => SeloNB(veredito.rotulo, cor: NBColors.ambarTexto, fundo: NBColors.ambarClaro),
        NivelVeredito.nao => SeloNB(veredito.rotulo, cor: NBColors.estouro, fundo: NBColors.estouroClaro),
      };
}

class _Atalho extends StatelessWidget {
  const _Atalho({required this.atalho, required this.onTap});
  final AtalhoSimulacao atalho;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => CartaoNB(
        onTap: onTap,
        cor: NBColors.papel,
        raio: NBRadius.campo,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        child: Row(children: [
          Text(atalho.emoji, style: const TextStyle(fontSize: 22)),
          const SizedBox(width: NBSpacing.s),
          Expanded(child: Text(atalho.nome, style: NBText.rotulo.copyWith(fontSize: 14))),
        ]),
      );
}
