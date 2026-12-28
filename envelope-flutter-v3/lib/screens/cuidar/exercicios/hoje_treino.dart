import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/ref_firme.dart';
import '../../../core/cuidar/exercicio/escolha_treino.dart';
import '../../../core/cuidar/exercicio/montar_treino.dart';
import '../../../core/cuidar/exercicio/movimentos.dart';
import '../../../core/cuidar/exercicio/perguntas.dart';
import '../../../core/cuidar/exercicio/semana_treino.dart' show TreinoFeito;
import '../../../core/providers/treino_provider.dart';
import '../../../ui/unicorn/unicorn.dart';
import '../pecas/linhas.dart';
import '../pecas/pecas.dart';
import '../pecas/tela_simples.dart' show BotaoGrande, abrirTela;
import 'acoes_treino.dart';
import 'aulas_ultrax.dart';
import 'caminhada_tela.dart';
import 'dificil_treino.dart';
import 'fim_treino.dart';
import 'folhas_treino.dart';
import 'midia_tela.dart';
import 'navegacao.dart';
import 'pagina_extra.dart';
import 'pecas_treino.dart';
import 'treino_de_hoje.dart';

/// A aba Hoje: pergunta como a pessoa chega, propõe e, depois, acolhe.
class HojeTreino extends ConsumerWidget {
  const HojeTreino(this.m, {super.key});
  final MeuTreino m;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final feito = m.deHoje.lastOrNull, tela = _tela(ref, feito);
    final andando = m.andando != null, extra = !m.perfil.alerta && (tela is _Proposta || tela is FimDeHoje || tela is HojeNao);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (andando) BotaoGrande(m.andando!.bike ? 'Voltar para a bicicleta' : 'Voltar para a caminhada', 'Ela continua contando', icone: 'sol', principal: true, onTap: () => abrirTela(context, const CaminhadaTela())),
      tela,
      if (extra && !andando) ...[
        Padding(padding: const EdgeInsets.fromLTRB(4, 12, 4, 10), child: Semantics(header: true, child: Text('Se quiser fazer outra coisa', style: forte.copyWith(fontSize: 18)))),
        const AulasECaminhada(),
      ],
      if (m.perfil.alerta && tela is! _Chegada) const DesafiosEMural(),
      const BotaoExtra(),
    ]);
  }

  Widget _tela(WidgetRef ref, TreinoFeito? feito) => switch (ref.watch(momentoHojeProvider)) {
      MomentoHoje.perguntar => _Chegada(m),
      MomentoHoje.propor => _Proposta(m),
      _ when feito != null && feito.json['como'] == null => EAgora(m, feito),
      _ when m.conversaDaSweet => SemanasDificeis(m),
      _ when m.hojeNao => const HojeNao(),
      _ when feito != null => FimDeHoje(m, feito),
      _ when m.chegou.isNotEmpty => _Proposta(m),
      _ => _Chegada(m),
    };
}

class _Chegada extends ConsumerWidget {
  const _Chegada(this.m);
  final MeuTreino m;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final obj = m.perfil.primeira('obj'), voltou = m.ad.volta > 0;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TituloTreino('Como você chega hoje?', onVoltar: () => Navigator.of(context).maybePop()),
      FalaCuidar.sweet(
        voltou
            ? 'Que bom ver você de novo! Sem conta atrasada: hoje é um dia novo.'
            : obj == null
                ? 'Um toque e eu escolho o melhor para hoje.'
                : 'Lembrei do seu motivo: ${perguntaDe('obj').nome(obj).toLowerCase()}.',
        humor: voltou ? UnicornMood.celebrate : UnicornMood.love,
      ),
      for (final e in jeitosDeChegar.entries)
        OpcaoTreino(e.value, onTap: () async {
          if (e.key != 'dor') return ref.chegar(e.key);
          final r = ref.firme, d = await folhaDorHoje(context, const []);
          if (d != null) r.chegar('dor', dor: d);
        }),
    ]);
  }
}

class _Proposta extends ConsumerWidget {
  const _Proposta(this.m);
  final MeuTreino m;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (:s, :passos) = treinoDeHoje(ref, m);
    final curto = m.ad.curto;
    final movs = {for (final x in passos) if (x.tipo == TipoPasso.movimento) x.mov}.toList();
    void muda(Sugestao n) => ref.read(sugestaoProvider.notifier).state = n;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TituloTreino('Seu treino de hoje', onVoltar: () => Navigator.of(context).maybePop()),
      FalaCuidar.happy(s.minutos <= 5 ? 'Pequeno e completo. Vamos?' : 'Tudo pronto. Eu conto, você só acompanha.'),
      CartaoCuidar(titulo: s.titulo, filhos: [
        Text('Cerca de ${minutosDe(passos)} min${movs.isEmpty ? '' : ' · ${movs.length} ${s.pratica == 'yoga' ? 'posturas' : 'movimentos'}'}', style: apoio),
        const SizedBox(height: 10),
        Text('Por que isso?', style: forte),
        Pontos(s.porque),
        BotaoLargo('Começar', tipo: TipoBotao.principal, onTap: () => ref.comecarTreino(m, s, passos: passos)),
        if (s.pratica == 'yoga' && m.aulasDe(s.yoga).isNotEmpty) BotaoLargo('Prefiro uma aula em vídeo', onTap: () => ref.irTreino(TelaTreino.aulas)),
        if (s.pratica != 'respirar' && s.minutos > curto)
          BotaoLargo('Hoje só cabem $curto minutos',
              onTap: () => muda(Sugestao(s.pratica, s.yoga, curto, ['Hoje o tempo é curto. $curto minutos contam igual.', ...s.porque.take(2)]))),
      ]),
      if (movs.isNotEmpty)
        CartaoCuidar(titulo: 'O que vem', filhos: [
          for (final (i, x) in movs.indexed)
            Linha(movimentos[x]!.nome, texto: movimentos[x]!.dica, traco: i > 0, inicio: Miniatura(x), fim: const Text('Ver'), onTap: () => folhaMovimento(context, ref, m, x)),
        ]),
      LinkCuidar('Trocar a prática', onTap: () async {
        final t = await folhaTrocarPratica(context, m.escolha);
        if (t != null) muda(Sugestao(t.p, t.y.isEmpty ? s.yoga : t.y, t.p == 'respirar' ? 3 : m.ad.dur, const ['Foi você quem escolheu.']));
      }),
      LinkCuidar('Hoje não', onTap: ref.hojeNao),
      LinkCuidar('Mudar como cheguei', onTap: ref.perguntarDeNovo),
    ]);
  }
}
