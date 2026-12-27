import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/cuidar/alimentos.dart' show junta;
import '../../../core/cuidar/exercicio/adaptacao.dart';
import '../../../core/cuidar/exercicio/escolha_treino.dart';
import '../../../core/cuidar/exercicio/perfil_treino.dart';
import '../../../core/cuidar/exercicio/perguntas.dart' show perguntaDe;
import '../../../core/cuidar/exercicio/semana_treino.dart';
import '../../../core/cuidar/horarios.dart';
import '../../../core/providers/treino_provider.dart';
import '../../../ui/theme/nb_theme.dart';
import '../pecas/linhas.dart';
import '../pecas/pecas.dart';
import 'acoes_treino.dart';
import 'folhas_treino.dart';
import 'navegacao.dart';
import 'pecas_treino.dart';

const _depois = {'acordar': 'Depois de acordar', 'trabalho': 'Depois de chegar do trabalho', 'banho': 'Antes do banho', 'dormir': 'Antes de dormir', 'varia': 'No momento que couber'};
const _saida = {
  'tempo': 'faltar tempo, faço a versão de 3 minutos', 'cansa': 'bater cansaço, faço uma prática leve', 'animo': 'faltar ânimo, faço só o primeiro movimento',
  'verg': 'der vergonha, lembro que ninguém vê o meu treino', 'chato': 'ficar chato, troco a prática',
};

List<String> _porques(PerfilTreino p) => p.alerta
    ? ['Você marcou: ${junta([for (final k in p.casos) perguntaDe('saude').nome(k).toLowerCase()])}. Primeiro o médico, depois o treino.']
    : [
        'A OMS recomenda força em dois ou mais dias da semana. Começamos pequeno e vamos até lá.',
        if (p.tem('sent', '8')) 'Você passa mais de 8 horas sentado: as pausas quebram esse tempo.',
        if (p.peso >= 1 || p.tem('obj', 'mente')) 'Yoga e força costumam ajudar o humor, além do corpo.',
        if (p.tem('respira', 'sim')) 'Respirar funcionou para você, então fica sempre à mão.',
        if (p.dores.isNotEmpty) 'Nenhum movimento que force as partes que doem.',
        if (p.tem('junto', 'sim')) 'Uma meta igual para a família, somada e sem ranking.',
      ];

/// O combinado da pessoa e a primeira prática.
class ComecoTreino extends ConsumerWidget {
  const ComecoTreino(this.m, {super.key});
  final MeuTreino m;

  /// Só aqui o módulo passa a valer: antes, a entrevista ainda está em aberto.
  Future<void> _firmar(WidgetRef ref) => ref.mudarTreino({
        'ok': true,
        if (m.comecou == null) 'inicio': chaveDia(m.agora),
        if (m.perfil.dados['nv'] != null && m.perfil.dados['nv0'] == null) 'nv0': m.perfil.niveis,
      });

  void _confiar(WidgetRef ref, String v) {
    m.ad.recomecarRitmo();
    ref.mudarTreino({'conf': v, 'min': v == 'sim' ? 5 : 3, 'ad': m.ad.json});
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = m.perfil, a = p.alerta, min = p.minimo, conf = p.confianca, para = p.primeira('para');
    final vezes = modeloDaSemana(p, m.ad.dias).where((x) => x == 'forca' || x == 'yoga').length;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TituloTreino('Seu começo', onVoltar: () => ref.irTreino(p.conversou ? TelaTreino.mim : TelaTreino.entendi)),
      FalaCuidar.happy(a
          ? 'Por enquanto, só respiração. O resto espera o médico liberar.'
          : '$vezes vezes na semana, $min minutos. Pequeno para caber. Os músculos se revezam a cada treino.'),
      CartaoCuidar(titulo: 'Seu combinado', filhos: [
        Text('${_depois[p.primeira('quando') ?? 'varia']}, ${a ? 'respiro por 3 minutos' : 'cuido de mim por $min minutos'}.', style: forte),
        if (para != null)
          Text('Se ${para == 'tempo' && min < 5 ? 'faltar tempo, faço só o primeiro movimento' : _saida[para]}.', style: NBText.corpo),
        if (p.sentadoDemais && !a) Text('A cada hora sentado, levanto e dou uma volta curta pela casa.', style: NBText.corpo),
      ]),
      if (!a) ...[
        CartaoCuidar(titulo: 'Uma semana sua', filhos: [
          for (final (i, t) in modeloDaSemana(p, m.ad.dias).indexed) LinhaDoDia(semanaCurta[i + 1], t, m.ad.dur, traco: i > 0),
        ]),
        CartaoCuidar(titulo: 'Você confia que consegue?', filhos: [
          Escolhas(const {'sim': 'Sim', 'talvez': 'Talvez', 'nao': 'É muito'}, marcada: conf, onTap: (v) => _confiar(ref, v)),
          if (conf == 'talvez') Text('Reduzi para 3 minutos. Melhor caber do que impressionar.', style: NBText.corpo),
          if (conf == 'nao') Text('Reduzi para 2 vezes de 3 minutos. Crescer é fácil depois que vira hábito.', style: NBText.corpo),
        ]),
      ],
      CartaoCuidar(titulo: 'Por que assim?', filhos: [
        Pontos(_porques(p)),
        Align(alignment: Alignment.centerLeft, child: TextButton(onPressed: () => folhaEstudos(context), child: const Text('Ver os estudos por trás'))),
      ]),
      BotaoLargo(a ? 'Respirar 3 minutos agora' : 'Fazer $min minutos agora', tipo: TipoBotao.principal, onTap: () {
        _firmar(ref);
        ref.chegar('bem');
        final s = m.escolha.sugerir('bem');
        ref.comecarTreino(m, Sugestao(s.pratica, s.yoga, s.pratica == 'respirar' ? 3 : min.clamp(3, 5), s.porque));
      }),
      LinkCuidar('Guardar meu plano e deixar para depois', onTap: () {
        _firmar(ref);
        ref.irHoje();
      }),
    ]);
  }
}

/// "Seg · 5 min · Força".
class LinhaDoDia extends StatelessWidget {
  const LinhaDoDia(this.dia, this.tipo, this.minutos, {super.key, this.traco = true, this.feito = false, this.hoje = false});
  final String dia, tipo;
  final int minutos;
  final bool traco, feito, hoje;

  @override
  Widget build(BuildContext context) => Container(
        constraints: const BoxConstraints(minHeight: 48),
        decoration: BoxDecoration(border: traco ? const Border(top: BorderSide(color: NBColors.linha)) : null),
        child: Row(children: [
          SizedBox(width: 56, child: Text(dia, style: forte.copyWith(color: hoje ? NBColors.verde : null))),
          Expanded(child: Text(tipo.isEmpty ? 'Livre' : feito ? 'Feito' : tipo == 'respirar' ? '3 min' : '$minutos min', style: tipo.isEmpty ? apoio : NBText.corpo)),
          if (tipo.isNotEmpty) Selo(nomeTipo[tipo]!, tom: tipo == 'forca' ? 0 : 2),
        ]),
      );
}
