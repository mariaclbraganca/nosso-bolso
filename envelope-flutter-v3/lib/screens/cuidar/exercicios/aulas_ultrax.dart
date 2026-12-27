import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/cuidar/exercicio/aula.dart';
import '../../../core/cuidar/exercicio/movimentos.dart';
import '../../../core/cuidar/exercicio/perfil_treino.dart';
import '../../../core/providers/treino_provider.dart';
import '../../../ui/theme/nb_theme.dart';
import '../mural/desafios_tela.dart';
import '../mural/mural_tela.dart';
import '../pecas/tela_simples.dart';
import 'caminhada_tela.dart';
import 'corda/corda_tela.dart';
import 'midia_tela.dart';
import 'navegacao.dart';
import 'ultrax_fala.dart';

/// As aulas do Ultrax, juntas pelo que ajudam.
const gruposDeAula = <(String, List<String>)>[
  ('Soltar o corpo e dormir melhor', ['crianca', 'joelho', 'paredep', 'borbol', 'relaxa']),
  ('Cuidar das costas', ['agulha', 'cobra', 'frente', 'gato', 'cachorro']),
  ('Levantar e se equilibrar', ['cadeira', 'arvore', 'agacha']),
  ('Ficar mais forte', ['parede', 'inclina', 'completa', 'ponte', 'inseto', 'prancha', 'perdig', 'superh']),
];

class AulasDoUltrax extends ConsumerStatefulWidget {
  const AulasDoUltrax({super.key});

  @override
  ConsumerState<AulasDoUltrax> createState() => _AulasDoUltraxState();
}

class _AulasDoUltraxState extends ConsumerState<AulasDoUltrax> {
  int? _g;

  @override
  Widget build(BuildContext context) {
    final m = ref.watch(meuTreinoProvider), aulas = ref.watch(aulasProvider).valueOrNull ?? const {};
    if (m == null) return const TelaSimples('Aulas de movimento', filhos: []);
    if (m.perfil.alerta) return TelaSimples('Aulas de movimento', filhos: [FalaUltrax(m.travaAula)]);
    if (_g == null) {
      return TelaSimples('Aulas de movimento', filhos: [
        const FalaUltrax('O que ajuda você agora? Escolha um grupo. Cada aula leva uns 2 minutos.'),
        for (final (i, (nome, l)) in gruposDeAula.indexed) Resposta(nome, texto: '${l.length} aulas', onTap: () => setState(() => _g = i)),
      ]);
    }
    final (nome, l) = gruposDeAula[_g!];
    return TelaSimples(nome, onVoltar: () => setState(() => _g = null), filhos: [
      const FalaUltrax('Toque em uma aula. Eu mostro devagar e a gente faz junto.'),
      CartaoCuidar(filhos: [
        for (final (i, x) in l.where(aulas.containsKey).indexed)
          if (serve(x, m.perfil, m.dia))
            Linha(aulas[x]!.titulo, traco: i > 0, inicio: Miniatura(x, ultima: true), fim: const Icon(Icons.play_circle_outline_rounded, color: NBColors.verde, semanticLabel: 'Assistir'), onTap: () {
              ref.read(aulaUltraxProvider.notifier).state = (mov: x, volta: ref.read(telaTreinoProvider));
              ref.irTreino(TelaTreino.ultrax);
              Navigator.of(context).pop();
            })
          else
            Linha(movimentos[x]!.nome, texto: 'Hoje não, para proteger você', traco: i > 0, inicio: Opacity(opacity: .4, child: Miniatura(x, ultima: true))),
      ]),
    ]);
  }
}

/// "Aulas e caminhada": os botões, em Hoje e em Trilhas.
class AulasECaminhada extends StatelessWidget {
  const AulasECaminhada({super.key});

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        BotaoGrande('Sair para caminhar', 'A partir de 5 minutos', icone: 'sol', onTap: () => abrirTela(context, const CaminhadaTela())),
        BotaoGrande('Andar de bicicleta', 'A partir de 10 minutos', icone: 'bike', onTap: () => abrirTela(context, const CaminhadaTela(bike: true))),
        BotaoGrande('Pular corda', 'Um jogo: do quintal até Saturno', icone: 'corda', onTap: () => abrirTela(context, const CordaTela())),
        BotaoGrande('Aulas do Ultrax', 'Vídeo e voz ensinando cada movimento', icone: 'passo', onTap: () => abrirTela(context, const AulasDoUltrax())),
        const DesafiosEMural(),
      ]);
}

/// Aparece também para quem está só com a respiração: lá os desafios são leves.
class DesafiosEMural extends StatelessWidget {
  const DesafiosEMural({super.key});

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        BotaoGrande('Desafios', 'Um convite por vez, sem prazo', icone: 'estrela', onTap: () => abrirTela(context, const DesafiosTela())),
        BotaoGrande('Mural da família', 'Fotos e conquistas da casa', icone: 'gente', onTap: () => abrirTela(context, const MuralTela())),
      ]);
}
