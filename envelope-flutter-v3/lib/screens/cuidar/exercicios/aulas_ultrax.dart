import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/cuidar/exercicio/aula.dart';
import '../../../core/cuidar/exercicio/protecao.dart';
import '../../../core/providers/treino_provider.dart';
import '../../../ui/theme/nb_theme.dart';
import '../mural/desafios_tela.dart';
import '../mural/fotos_passeio_tela.dart';
import '../mural/mural_tela.dart';
import '../pecas/tela_simples.dart';
import 'caminhada_tela.dart';
import 'com_cuidado.dart';
import 'corda/corda_tela.dart';
import 'midia_tela.dart';
import 'treino_de_hoje.dart';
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
        FalaUltrax('Aqui você aprende um movimento de cada vez.${faltaTreinar(m) ? ' Para treinar, toque em “Fazer o treino de hoje”.' : ''}'),
        IrAoTreinoDeHoje(m, fecha: true),
        for (final (i, (nome, l)) in gruposDeAula.indexed) Resposta(nome, texto: '${l.length} aulas', onTap: () => setState(() => _g = i)),
      ]);
    }
    final (nome, todas) = gruposDeAula[_g!];
    final l = [for (final x in todas) if (aulas.containsKey(x)) x];
    final hoje = faltaTreinar(m) ? {for (final x in treinoDeHoje(ref, m).passos) x.mov} : const <String>{};
    Protecao de(String x) => protecaoDe(x, m.perfil, m.dia);
    final livres = l.where((x) => de(x).livre), outras = l.where((x) => !de(x).livre);
    Widget linha(String x, bool traco) {
      final p = de(x), fechado = p.cuidado == Cuidado.fechado;
      return Linha(aulas[x]!.titulo,
          texto: !p.livre ? p.motivo : hoje.contains(x) ? 'Está no seu treino de hoje' : null,
          traco: traco,
          inicio: Opacity(opacity: fechado ? .4 : 1, child: Miniatura(x, ultima: true)),
          fim: fechado ? null : const Icon(Icons.play_circle_outline_rounded, color: NBColors.verde, semanticLabel: 'Assistir'),
          onTap: fechado ? null : () async {
            if (await abrirAulaUltrax(context, ref, m, x) && context.mounted) Navigator.of(context).pop();
          });
    }

    return TelaSimples(nome, onVoltar: () => setState(() => _g = null), filhos: [
      const FalaUltrax('Toque em uma aula. Eu mostro devagar e a gente faz junto.'),
      if (livres.isNotEmpty) CartaoCuidar(titulo: 'Pode fazer', filhos: [for (final (i, x) in livres.indexed) linha(x, i > 0)]),
      if (outras.isNotEmpty) CartaoCuidar(titulo: 'Pedem atenção', filhos: [for (final (i, x) in outras.indexed) linha(x, i > 0)]),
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
        if (!kIsWeb) BotaoGrande('Fotos dos passeios', 'Só suas. Dá para guardar no Google Drive', icone: 'camera', onTap: () => abrirTela(context, const FotosPasseioTela())),
      ]);
}
