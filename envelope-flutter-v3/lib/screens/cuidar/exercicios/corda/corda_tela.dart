import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/cuidar/exercicio/corda.dart';
import '../../../../core/providers/treino_provider.dart';
import '../../../../ui/theme/nb_theme.dart';
import '../../pecas/tela_simples.dart';
import '../acoes_treino.dart';
import '../pecas_treino.dart' show BarraProgresso;
import '../ultrax_fala.dart';
import 'aprender_corda.dart';
import 'cena_corda.dart';
import 'fim_corda.dart';
import 'jogo_corda.dart';
import 'mapa_corda.dart';

extension AcoesCorda on WidgetRef {
  Future<void> mudarCorda(Corda c, Map<String, dynamic> campos) => mudarTreino({'corda': c.com(campos)});
}

/// Pular corda: a meta, a viagem e o jogo.
class CordaTela extends ConsumerStatefulWidget {
  const CordaTela({super.key});

  @override
  ConsumerState<CordaTela> createState() => _CordaTelaState();
}

class _CordaTelaState extends ConsumerState<CordaTela> {
  JogoCorda? _jogo;
  ResultadoCorda? _fim;

  void _terminou(JogoCorda j, int s) {
    final m = ref.read(meuTreinoProvider)!, ganhas = j.estrelas(s);
    final r = (antes: m.corda, ganhas: ganhas, segundos: j.pulados(s), semPulo: j.semPulo);
    if (r.segundos > 0) {
      ref.guardarCorda(m, (s / 60).round().clamp(1, 30), parou: s < j.total);
      ref.mudarCorda(m.corda, {'est': m.corda.estrelas + ganhas});
    }
    setState(() {
      _jogo = null;
      _fim = r;
    });
  }

  @override
  Widget build(BuildContext context) {
    final m = ref.watch(meuTreinoProvider);
    if (m == null) return const TelaSimples('Pular corda', filhos: [Center(child: CircularProgressIndicator())]);
    if (_fim case final r?) return FimCorda(r);
    if (_jogo case final j?) return PartidaCorda(jogo: j, corda: m.corda, voz: m.voz, musica: m.musica, onFim: (s) => _terminou(j, s));
    if (m.perfil.alerta) return const TelaSimples('Pular corda', filhos: [FalaUltrax('Você marcou um cuidado de saúde. A corda fica para depois de falar com um médico.')]);
    return _antes(m);
  }

  Widget _antes(MeuTreino m) {
    final c = m.corda, semPulo = cordaSemPulo(m.perfil, m.dia), ontem = pulouOntem(m.treinos, m.agora), feitos = diasPulados(m.treinos, m.agora);
    final j = JogoCorda(nivel: semPulo ? 0 : c.nivel, rodadas: c.rodadas, semPulo: semPulo), ultimo = c.lugar == lugaresDaCorda.length - 1;
    return TelaSimples('Pular corda', filhos: [
      FalaUltrax(m.dia.comeuHaPouco
          ? 'Você comeu há pouco. A corda fica melhor daqui a uma hora.'
          : semPulo
              ? 'Hoje a corda é sem pular, para proteger você. A viagem anda igual.'
              : ontem
                  ? 'Você pulou ontem. Hoje as pernas pedem descanso. Uma caminhada cai bem.'
                  : 'Bora viajar pulando? Cada 5 segundos valem uma estrela.'),
      CenaCorda(lugar: c.lugar, gesto: semPulo ? GestoCorda.marcha : GestoCorda.pula, cor: c.cor, altura: 250),
      const SizedBox(height: 12),
      CartaoCuidar(titulo: 'Você está em: ${lugaresDaCorda[c.lugar].nome}', filhos: [
        if (ultimo)
          Text('${c.estrelas} estrelas. Você chegou ao fim do mapa!', style: NBText.corpo)
        else ...[
          BarraProgresso(caminhoAte(c.estrelas), NBColors.ambarBarra),
          const SizedBox(height: 6),
          Text('Faltam ${lugaresDaCorda[c.lugar + 1].estrelas - c.estrelas} estrelas para: ${lugaresDaCorda[c.lugar + 1].nome}', style: apoio),
        ],
        LinkCuidar('Ver o mapa e trocar a corda', onTap: () => abrirTela(context, const MapaCorda())),
      ]),
      BotaoLargo(ontem && !semPulo ? 'Pular mesmo assim' : 'Começar', tipo: ontem || m.dia.comeuHaPouco ? TipoBotao.contorno : TipoBotao.principal, onTap: () => setState(() => _jogo = j)),
      Nota('Leva ${(j.total / 60).ceil()} minutos, com o aquecimento e o descanso.', meio: true),
      BotaoGrande('Nunca pulei. Me ensina', 'Cinco passos, sem pressa', icone: 'livro', onTap: () => abrirTela(context, const AprenderCorda())),
      CartaoCuidar(titulo: 'Minha meta', filhos: [
        Text('Dias por semana', style: forte),
        Fichas({for (final d in diasDaCorda) '$d': d == 1 ? '1 dia' : '$d dias'}, marcadas: ['${c.dias}'], onTap: (k) => ref.mudarCorda(c, {'dias': int.parse(k)})),
        const SizedBox(height: 12),
        Text('Rodadas por vez', style: forte),
        Fichas({for (final r in rodadasDaCorda) '$r': '$r rodadas'}, marcadas: ['${c.rodadas}'], onTap: (k) => ref.mudarCorda(c, {'rod': int.parse(k)})),
        const SizedBox(height: 14),
        MetaDaSemana(feitos, c.dias),
      ]),
      const CartaoCuidar(titulo: 'Antes de pular', cor: NBColors.ambarClaro, filhos: [
        Pontos([
          'Tênis no pé e espaço livre em volta e no alto.',
          'Deixe o celular em pé na sua frente, longe da corda.',
          'Sem corda em casa? Gire as mãos e pule igual.',
          'Doeu a canela, o joelho, ou escapou xixi? Pare por hoje e conte a um profissional de saúde.',
        ]),
      ]),
    ]);
  }
}

/// Uma bolinha por dia da meta; passar dela não vira cobrança maior.
class MetaDaSemana extends StatelessWidget {
  const MetaDaSemana(this.feitos, this.meta, {super.key});
  final int feitos, meta;

  @override
  Widget build(BuildContext context) => Row(children: [
        for (var i = 0; i < meta; i++)
          Container(
            width: 36, height: 36, margin: const EdgeInsets.only(right: 8), alignment: Alignment.center,
            decoration: BoxDecoration(shape: BoxShape.circle, color: i < feitos ? NBColors.verde : NBColors.linha),
            child: i < feitos ? const ExcludeSemantics(child: Icone('ok', tamanho: 22, cor: Colors.white)) : null,
          ),
        Expanded(child: Text(feitos >= meta ? 'Meta da semana feita!' : '$feitos de $meta nesta semana', style: apoio)),
      ]);
}
