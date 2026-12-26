import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/cuidar/exercicio/adaptacao.dart' show Grupo;
import '../../../core/cuidar/exercicio/evolucao.dart';
import '../../../core/cuidar/exercicio/movimentos.dart';
import '../../../core/providers/treino_provider.dart';
import '../../../ui/theme/nb_theme.dart';
import '../../../ui/unicorn/unicorn.dart';
import '../pecas/linhas.dart';
import '../pecas/pecas.dart';
import 'evolucao_corpo.dart';
import 'evolucao_sinto.dart';
import 'folhas_treino.dart';
import 'navegacao.dart';
import 'pecas_treino.dart';

/// Minha evolução: treino, corpo e como a pessoa se sente. Só ela vê.
class EvolucaoTela extends ConsumerWidget {
  const EvolucaoTela(this.m, {super.key});
  final MeuTreino m;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final aba = ref.watch(abaEvolucaoProvider);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TituloTreino('Minha evolução', onVoltar: () => ref.irTreino(TelaTreino.semana)),
      Escolhas(const {'0': 'Treino', '1': 'Corpo', '2': 'Como me sinto'}, marcada: '$aba', onTap: (v) => ref.read(abaEvolucaoProvider.notifier).state = int.parse(v)),
      const SizedBox(height: 4),
      if (m.numeroSemana > 1 && horaDoRetrato(m.retratos, m.numeroSemana, m.medidasQueQuer))
        CartaoCuidar(titulo: 'Retrato do mês', filhos: [
          Text('Uma vez por mês, leva 1 minuto.', style: NBText.corpo),
          BotaoLargo('Fazer agora', tipo: TipoBotao.principal, onTap: () {
            ref.read(rascunhoRetratoProvider.notifier).state = Retrato(semana: m.numeroSemana);
            ref.irTreino(TelaTreino.retrato);
          }),
        ]),
      switch (aba) { 0 => _Treino(m), 1 => EvolucaoCorpo(m), _ => EvolucaoSinto(m) },
      Text('Só você vê esta tela.', textAlign: TextAlign.center, style: apoio),
    ]);
  }
}

class _Treino extends ConsumerWidget {
  const _Treino(this.m);
  final MeuTreino m;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = [for (final g in passosDoGrupo.keys) ForcaDoGrupo(g, m.ad)], sobe = l.where((x) => x.subiu).length, p = m.perfil;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      FalaCuidar.happy(
        sobe > 0 ? '$sobe dos 5 grupos já ${sobe == 1 ? 'está mais forte' : 'estão mais fortes'} do que no começo.' : 'Estamos no começo. Cada treino vai aparecer aqui.',
        humor: sobe > 0 ? UnicornMood.celebrate : UnicornMood.focus,
      ),
      CartaoCuidar(titulo: 'Sua força', filhos: [
        for (final (i, x) in l.indexed)
          Linha(nomeDoGrupo[x.grupo]!,
              traco: i > 0,
              texto: '${x.subiu ? 'Começo: ${x.comeco}\n' : ''}Agora: ${x.hoje}',
              selo: x.subiu ? Selo(x.passoNovo ? 'Novo passo' : 'Subiu') : null),
      ]),
      if (p.sentarComeco > 0)
        CartaoCuidar(titulo: 'Sentar e levantar em 30 segundos', filhos: [
          Text('Começo: ${p.sentarComeco} vezes', style: forte),
          if (p.sentar != p.sentarComeco) Text('Agora: ${p.sentar} vezes', style: forte),
          if (m.numeroSemana >= 12 && !p.alerta)
            BotaoLargo('Fazer de novo agora', onTap: () => ref.irTreino(TelaTreino.descobre))
          else
            Text('Fazemos de novo na semana 12.', style: apoio),
        ]),
      if (m.minutosPorSemana.any((x) => x > 0)) MinutosPorSemana(m.minutosPorSemana),
      CartaoCuidar(titulo: 'O que ajustei no seu treino', filhos: [
        if (m.ad.log.isEmpty) Text('Nada ainda. Os ajustes aparecem aqui, com o motivo.', style: NBText.corpo) else ListaMudancas(m.ad.log),
        BotaoLargo('Como o app decide', onTap: () => folhaRegras(context)),
      ]),
    ]);
  }
}

/// Barras das últimas 12 semanas; o toque diz quantos minutos.
class MinutosPorSemana extends StatefulWidget {
  const MinutosPorSemana(this.minutos, {super.key});
  final List<int> minutos;

  @override
  State<MinutosPorSemana> createState() => _MinutosPorSemanaState();
}

class _MinutosPorSemanaState extends State<MinutosPorSemana> {
  int? _qual;

  @override
  Widget build(BuildContext context) {
    final l = widget.minutos, de = l.length > 12 ? l.length - 12 : 0, maior = l.skip(de).fold(1, (a, b) => a > b ? a : b);
    final q = _qual ?? l.length - 1, com = l.where((x) => x > 0).length;
    return CartaoCuidar(titulo: 'Minutos por semana', filhos: [
      Text('${l.fold(0, (a, b) => a + b)} minutos ao todo, em $com ${com == 1 ? 'semana' : 'semanas'}.', style: NBText.corpo),
      const SizedBox(height: 10),
      SizedBox(
        height: 130,
        child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          for (var i = de; i < l.length; i++)
            Expanded(
              child: Semantics(
                button: true,
                selected: i == q,
                label: 'Semana ${i + 1}: ${l[i]} minutos',
                excludeSemantics: true,
                child: InkWell(
                  onTap: () => setState(() => _qual = i),
                  child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                    Container(
                      width: 18,
                      height: 100 * l[i] / maior + 2,
                      decoration: BoxDecoration(color: i == q ? NBColors.verdeProfundo : NBColors.verde.withValues(alpha: .55), borderRadius: const BorderRadius.vertical(top: Radius.circular(4))),
                    ),
                    const SizedBox(height: 4),
                    FittedBox(child: Text('${i + 1}', style: apoio.copyWith(fontSize: 13), textScaler: TextScaler.noScaling)),
                  ]),
                ),
              ),
            ),
        ]),
      ),
      const SizedBox(height: 6),
      Text('Semana ${q + 1}: ${l[q] > 0 ? '${l[q]} minutos' : 'semana de descanso'}', textAlign: TextAlign.center, style: forte),
    ]);
  }
}

/// Quantas vezes cada grupo treinou.
Map<String, int> vezesPorGrupo(Map<String, Grupo> g) => {for (final e in g.entries) e.key: e.value.feitos};
