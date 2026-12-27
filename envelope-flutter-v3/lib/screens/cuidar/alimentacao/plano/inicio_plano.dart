import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/cuidar/anamnese.dart' show conferirCorpo;
import '../../../../core/cuidar/plano_alimentar/perguntas.dart';
import '../../../../core/cuidar/plano_alimentar/respostas.dart';
import '../../../../core/providers/cuidar_provider.dart';
import '../../../../core/providers/plano_alimentar_provider.dart';
import '../../../../ui/theme/nb_theme.dart';
import '../../../sheets/comum.dart' show avisar;
import '../../pecas/folha.dart';
import '../../pecas/linhas.dart';
import '../../pecas/pecas.dart';
import '../despensa/guia.dart';
import '../navegacao.dart';
import 'navegar_plano.dart';

/// O convite da entrevista e o ponto de volta de quem parou.
class InicioPlano extends ConsumerWidget {
  const InicioPlano(this.m, {super.key});
  final MeuPlano m;

  void _apagar(WidgetRef ref) {
    final g = ref.read(guardaPlanoProvider), antes = {'r': null, 'trocas': null, 'q': null, 'fim': null, ...g.secao};
    g.guardar({'r': {}, 'trocas': {}, 'q': null, 'fim': false});
    avisar('Respostas apagadas.', desfazer: () => g.guardar(antes));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final n = m.p.respondidas, total = m.p.visiveis.length;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const TopoComida('Conhecer você para montar o plano', para: TelaComida.meu),
      const GuiaRaposa('Vou fazer uma pergunta por vez. No fim eu mostro o que entendi, e você corrige. Pode parar quando quiser.'),
      CartaoCuidar(titulo: 'São 7 partes curtas e o plano no fim', filhos: [
        Text('$total perguntas, uns 10 minutos. Quase tudo é só tocar.', style: NBText.corpo),
        const SizedBox(height: 6),
        Text('Pode pular qualquer uma. O que você já me contou vem marcado: é só conferir.', style: apoio),
      ]),
      if (m.comecou) ...[
        BotaoLargo(m.pronto || n >= total ? 'Ver meu plano alimentar' : 'Continuar ($n de $total respondidas)', tipo: TipoBotao.principal, onTap: ref.continuarEntrevista),
        if (m.pronto) LinkCuidar('Conferir ou corrigir minhas respostas', onTap: () => ref.irComida(TelaComida.planoEntendi)),
        LinkCuidar('Apagar e começar de novo', onTap: () => _apagar(ref)),
      ] else
        BotaoLargo('Começar', tipo: TipoBotao.principal, onTap: () => ref.irComida(TelaComida.planoSei)),
      LinkCuidar('Ver todas as perguntas antes', onTap: () => ref.irComida(TelaComida.planoLista)),
      const SizedBox(height: 8),
      Text('Só você vê as respostas. Eu organizo sua comida, mas quem confirma o plano é o médico ou nutricionista.', style: apoio),
    ]);
  }
}

/// Idade, altura e peso que o app já tem, para conferir.
class SeiPlano extends ConsumerStatefulWidget {
  const SeiPlano(this.m, {super.key});
  final MeuPlano m;

  @override
  ConsumerState<SeiPlano> createState() => _SeiPlanoState();
}

class _SeiPlanoState extends ConsumerState<SeiPlano> {
  static String _t(num? v) => v == null ? '' : '$v'.replaceAll('.', ',');
  late final _idade = TextEditingController(text: _t(widget.m.m.eu.idade)), _altura = TextEditingController(text: _t(widget.m.m.eu.altura)), _peso = TextEditingController(text: _t(widget.m.m.eu.peso));
  String? _erro;

  @override
  void dispose() {
    for (final c in [_idade, _altura, _peso]) {
      c.dispose();
    }
    super.dispose();
  }

  void _comecar() {
    final campos = [_idade.text, _altura.text, _peso.text];
    final e = campos.any((x) => x.trim().isEmpty) ? 'Preciso dos três para calcular a quantidade de comida.' : conferirCorpo(campos[0], campos[1], campos[2]);
    if (e != null) return setState(() => _erro = e);
    final [i, a, p] = [for (final x in campos) num.parse(x.trim().replaceAll(',', '.'))];
    ref.read(cuidarProvider.notifier).guardarSecao('anamnese', {'idade': i, 'altura': a, 'peso': p});
    if (widget.m.pronto) return ref.irComida(TelaComida.plano);
    if (!widget.m.comecou) ref.read(guardaPlanoProvider).guardar({'r': respostasDoRetrato(widget.m.m.eu)});
    final parou = widget.m.parou;
    ref.abrirPergunta(widget.m.p.visiveis.any((x) => x.chave == parou) ? parou! : perguntasPlano.first.chave);
  }

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        TopoComida('Isto eu já sei', para: widget.m.pronto ? TelaComida.plano : TelaComida.planoInicio),
        const GuiaRaposa('Isto veio da sua ficha. Confira os três números. Se algum mudou, corrija aqui.'),
        CartaoCuidar(filhos: [
          for (final (c, nome, unidade) in [(_idade, 'Idade', 'Em anos'), (_altura, 'Altura', 'Em centímetros'), (_peso, 'Peso', 'Em quilos')])
            LinhaCampo(
              rotulo: nome,
              apoio: unidade,
              campo: SizedBox(
                width: 128,
                child: TextField(
                    controller: c,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    maxLength: 5,
                    textAlign: TextAlign.center,
                    scrollPadding: const EdgeInsets.fromLTRB(20, 80, 20, 140),
                    decoration: const InputDecoration(counterText: '', hintText: '-')),
              ),
            ),
          ErroFolha(_erro),
        ]),
        CartaoCuidar(titulo: 'O resto vem marcado', filhos: [Text('O que você já contou no seu retrato aparece marcado nas perguntas. Os exames que você guardou também entram.', style: NBText.corpo)]),
        BotaoLargo('Está certo, continuar', tipo: TipoBotao.principal, onTap: _comecar),
      ]);
}

/// Todas as perguntas e o motivo de cada uma, para quem quer ler antes.
class ListaPerguntasPlano extends ConsumerWidget {
  const ListaPerguntasPlano({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const TopoComida('Todas as perguntas', para: TelaComida.planoInicio),
        const GuiaRaposa('Toque em uma parte para ler as perguntas e o motivo de cada uma.'),
        for (final (i, nome) in partesPlano.indexed)
          CartaoCuidar(filhos: [
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              shape: const Border(),
              title: Text('${i + 1}. $nome', style: forte),
              children: [for (final (n, p) in perguntasPlano.where((x) => x.parte == i).indexed) Linha(p.titulo, texto: p.motivo, traco: n > 0)],
            ),
          ]),
        BotaoLargo('Voltar', tipo: TipoBotao.principal, onTap: () => ref.irComida(TelaComida.planoInicio)),
      ]);
}
