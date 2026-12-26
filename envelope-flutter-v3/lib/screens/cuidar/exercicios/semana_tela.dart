import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/cuidar/exercicio/adaptacao.dart';
import '../../../core/cuidar/exercicio/movimentos.dart';
import '../../../core/cuidar/horarios.dart';
import '../../../core/providers/treino_provider.dart';
import '../../../ui/theme/nb_theme.dart';
import '../pecas/folha.dart';
import '../pecas/linhas.dart';
import '../pecas/pecas.dart';
import 'acoes_treino.dart';
import 'comeco.dart' show LinhaDoDia;
import 'navegacao.dart';
import 'pecas_treino.dart';

class SemanaTreino extends ConsumerWidget {
  const SemanaTreino(this.m, {super.key});
  final MeuTreino m;
  static const _fases = [('Aparecer', 'até 5 min'), ('Firmar', '10 min'), ('Fortalecer', '20 min')];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = m.ad.dur, fase = d < 10 ? 0 : d < 20 ? 1 : 2, maior = m.ad.maior;
    final trabalhados = {for (final e in m.ad.grupos.entries) if (e.value.feitos > 0) e.key};
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TituloTreino(m.numeroSemana <= 12 ? 'Semana ${m.numeroSemana} de 12' : 'Semana ${m.numeroSemana}'),
      CartaoCuidar(titulo: 'Sua fase', filhos: [
        for (final (i, f) in _fases.indexed)
          Linha(f.$1, texto: f.$2, traco: i > 0, selo: i == fase ? const Selo('Você está aqui') : i < fase ? const Selo('Feita') : null),
        Text('Você muda de fase pelo que dá conta de fazer, não pelo calendário.', style: apoio),
      ]),
      if (maior != null)
        CartaoCuidar(titulo: 'Cabe um pouco mais?', filhos: [
          Text('Foram duas semanas completas. Posso passar para ${maior['dias'] != null ? '${maior['dias']} dias por semana' : '${maior['dur']} minutos por treino'}.', style: NBText.corpo),
          BotaoLargo('Cabe', tipo: TipoBotao.principal, onTap: () {
            m.ad.aceitarSemana();
            ref.guardarAd(m);
          }),
          BotaoLargo('Deixar como está', onTap: () {
            m.ad.recusarSemana();
            ref.guardarAd(m);
          }),
        ]),
      CartaoCuidar(titulo: 'Sua semana', filhos: [
        for (final (i, x) in m.semana.indexed)
          LinhaDoDia(semanaCurta[diaDaSemana(x.dia)], m.perfil.alerta && x.tipo.isNotEmpty ? 'respirar' : x.tipo, d, traco: i > 0, feito: x.feito, hoje: x.hoje),
        Text('Os dias se ajustam a você. Perdeu um, ele só anda para a frente.', style: apoio),
      ]),
      CartaoCuidar(titulo: 'Corpo todo na semana', filhos: [
        Wrap(spacing: 6, runSpacing: 6, children: [for (final e in nomeDoGrupo.entries) Selo(e.value, tom: trabalhados.contains(e.key) ? 0 : 2)]),
        const SizedBox(height: 6),
        Text('Os treinos se revezam até passar por todos os grupos.', style: apoio),
      ]),
      BotaoLargo('Ver minha evolução', onTap: () => ref.irTreino(TelaTreino.evolucao)),
      const SizedBox(height: 12),
      const _Antigos(),
      CartaoCuidar(titulo: 'Em família', filhos: [
        Text('Juntos, vocês somam os cuidados da semana, sem ranking.', style: NBText.corpo),
        Text('Aqui aparece só "cuidou de si hoje". Nada sobre humor, dor ou treino de cada um.', style: apoio),
      ]),
    ]);
  }
}

/// O que foi registrado antes deste módulo novo.
class _Antigos extends ConsumerWidget {
  const _Antigos();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = [for (final d in ref.watch(treinosAntigosProvider).valueOrNull ?? const <Map<String, dynamic>>[]) if ((d['exercicios'] as List?)?.isNotEmpty == true) d];
    if (l.isEmpty) return const SizedBox.shrink();
    String dia(Object? t) {
      final d = DateTime.tryParse('$t');
      return d == null ? '' : '${semanaCurta[diaDaSemana(d)]}, ${'${d.day}'.padLeft(2, '0')}/${'${d.month}'.padLeft(2, '0')}';
    }

    return Atalho('livro', 'Exercícios anteriores', 'O que você registrou antes', onTap: () => abrirFolha(context, 'Exercícios anteriores', (c, _) => [
          for (final (i, d) in l.indexed)
            Linha(dia(d['data']), texto: [for (final x in d['exercicios'] as List) '${x['nome']}, ${x['duracao_min']} min'].join('. '), traco: i > 0),
          BotaoLargo('Fechar', onTap: () => Navigator.pop(c)),
        ]));
  }
}
