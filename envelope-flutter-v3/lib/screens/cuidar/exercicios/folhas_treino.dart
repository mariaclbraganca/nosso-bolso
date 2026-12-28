import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/cuidar/exercicio/aula.dart';
import '../../../core/cuidar/exercicio/escolha_treino.dart';
import '../../../core/cuidar/exercicio/estudos.dart';
import '../../../core/cuidar/exercicio/movimentos.dart';
import '../../../core/cuidar/exercicio/perfil_treino.dart';
import '../../../core/cuidar/exercicio/protecao.dart';
import '../../../core/providers/ref_firme.dart';
import '../../../core/providers/treino_provider.dart';
import '../../../ui/theme/nb_theme.dart';
import '../../sheets/comum.dart' show avisar;
import '../pecas/folha.dart';
import '../pecas/linhas.dart';
import '../pecas/pecas.dart';
import 'acoes_treino.dart';
import 'com_cuidado.dart';
import 'corpo.dart';
import 'midia_tela.dart';
import 'pecas_treino.dart';

/// Abre o discador com o número pronto; quem liga é a pessoa.
Future<void> ligar(String numero) async {
  try {
    if (await launchUrl(Uri(scheme: 'tel', path: numero))) return;
  } catch (_) {/* sem telefone neste aparelho */}
  avisar('Não consegui abrir o telefone. Disque $numero.', erro: true);
}

Future<void> abrirEndereco(String url) async {
  try {
    if (await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication)) return;
  } catch (_) {/* sem navegador */}
  avisar('Não consegui abrir agora.', erro: true);
}

/// A pessoa diz que o médico já olhou o caso; ou volta a se proteger.
Future<void> conversaComMedico(BuildContext context, WidgetRef ref, PerfilTreino p) async {
  ref = ref.firme;
  if (!p.alerta) return ref.mudarEntrevista({'medico_treino': false});
  final sim = await abrirFolha<bool>(context, 'O médico já liberou?', (c, _) => [
        Text('Os treinos começam leves. Siga os cuidados que o médico passou e pare se passar mal.', style: NBText.corpo),
        BotaoLargo('Sim, já conversei e posso treinar', tipo: TipoBotao.principal, onTap: () => Navigator.pop(c, true)),
        BotaoLargo('Ainda não', onTap: () => Navigator.pop(c)),
      ]);
  if (sim == true) ref.mudarEntrevista({'medico_treino': true});
}

/// Dor no peito, falta de ar ou tontura. Devolve true para encerrar.
Future<bool?> folhaPassandoMal(BuildContext context) => abrirFolha<bool>(context, 'Pare agora e sente-se', (c, _) => [
      Text('Dor no peito, falta de ar forte ou desmaio pedem ajuda imediata.', style: NBText.corpo),
      const SizedBox(height: 6),
      Text('Ligue 192, SAMU. Avise quem estiver por perto.', style: forte),
      BotaoLargo('Ligar 192', tipo: TipoBotao.principal, onTap: () => ligar('192')),
      BotaoLargo('Encerrar o treino', onTap: () => Navigator.pop(c, true)),
    ]);

/// Uma só parte do corpo; null = foi engano.
Future<String?> folhaOndeDoeu(BuildContext context) => abrirFolha<String>(context, 'Onde doeu?', (c, _) => [
      Text('Se for dor no peito, falta de ar forte ou tontura, ligue 192.', style: NBText.corpo),
      const SizedBox(height: 10),
      ListaRegioes(onTap: (k) => Navigator.pop(c, k)),
      BotaoLargo('Foi engano, voltar', onTap: () => Navigator.pop(c)),
    ]);

/// "Com dor": onde dói hoje, pode ser mais de um lugar.
Future<List<String>?> folhaDorHoje(BuildContext context, List<String> antes) {
  var l = [...antes];
  return abrirFolha<List<String>>(context, 'Onde dói hoje?', (c, mudar) => [
        ListaRegioes(marcadas: l, onTap: (k) => mudar(() => l = l.contains(k) ? [for (final x in l) if (x != k) x] : [...l, k])),
        BotaoLargo('Continuar', tipo: TipoBotao.principal, onTap: () => Navigator.pop(c, l)),
        BotaoLargo('Voltar', onTap: () => Navigator.pop(c)),
      ]);
}

/// Trocar a prática do dia; o que não é seguro agora aparece fechado, com o motivo.
Future<({String p, String y})?> folhaTrocarPratica(BuildContext context, Escolha e) {
  final forca = e.travaForca(), yoga = e.travaYoga();
  return abrirFolha(context, 'Trocar a prática', (c, _) => [
        OpcaoTreino('Força de corpo todo', sub: forca, onTap: forca.isNotEmpty ? null : () => Navigator.pop(c, (p: 'forca', y: ''))),
        for (final y in roteirosYoga.entries)
          OpcaoTreino(y.value.$1, sub: yoga, onTap: yoga.isNotEmpty ? null : () => Navigator.pop(c, (p: 'yoga', y: y.key))),
        OpcaoTreino('Respiração para acalmar', onTap: () => Navigator.pop(c, (p: 'respirar', y: ''))),
        BotaoLargo('Fechar', onTap: () => Navigator.pop(c)),
      ]);
}

/// O movimento de perto, com a aula do Ultrax quando existe.
Future<void> folhaMovimento(BuildContext context, WidgetRef ref, MeuTreino m, String mov, {String? titulo, String? nota}) {
  final x = movimentos[mov]!, aula = ref.read(aulasProvider).valueOrNull?.containsKey(mov) == true;
  final p = protecaoDe(mov, m.perfil, m.dia);
  var devagar = false;
  return abrirFolha(context, titulo ?? x.nome, (c, mudar) => [
        MostraMovimento(mov, devagar: devagar),
        const SizedBox(height: 10),
        Text(x.dica, style: NBText.corpo),
        if (x.facil != null) Text('Mais fácil: ${x.facil}', style: NBText.corpo),
        if (nota != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(nota, style: apoio)),
        if (!p.livre) Padding(padding: const EdgeInsets.only(top: 8), child: Text('${p.motivo}.', style: forte)),
        if (aula && p.cuidado != Cuidado.fechado)
          BotaoLargo('Aprender com o Ultrax', tipo: TipoBotao.principal, onTap: () {
            Navigator.pop(c);
            abrirAulaUltrax(context, ref, m, mov);
          }),
        if (videoDoMovimento.containsKey(mov)) BotaoLargo(devagar ? 'Velocidade normal' : 'Ver devagar', onTap: () => mudar(() => devagar = !devagar)),
        BotaoLargo('Fechar', onTap: () => Navigator.pop(c)),
      ]);
}

const _regras = [
  ('Foi fácil, ou dois treinos na medida', 'Mais repetições em cada grupo que foi bem.'),
  ('Firmou o movimento', 'O app propõe o próximo passo, e você decide.'),
  ('Difícil em dois treinos seguidos', 'Menos repetições naquele grupo. Se continuar, volta um movimento.'),
  ('Dois treinos inteiros difíceis', 'Todos os grupos ficam mais leves de uma vez.'),
  ('Dois treinos pela metade', 'O treino fica mais curto. O que faltou vem primeiro no próximo.'),
  ('Duas semanas com metade dos dias ou menos', 'A semana fica menor, até caber.'),
  ('Dias sem treinar', 'Até 6, nada muda. Depois, recomeça mais leve conforme o tempo parado.'),
  ('Treino curto', 'Os grupos se revezam: quem ficou de fora entra primeiro no próximo.'),
  ('Doeu', 'O movimento sai. Dor não conta como dificuldade.'),
];

Future<void> folhaRegras(BuildContext context) => abrirFolha(context, 'Como o app decide', (c, _) => [
      for (final (i, (t, q)) in _regras.indexed) Linha(t, texto: q, traco: i > 0),
      Text('Aliviar é automático, e você pode desfazer. Para trocar de movimento ou aumentar a semana, o app sempre pergunta.', style: apoio),
      BotaoLargo('Fechar', onTap: () => Navigator.pop(c)),
    ]);

Future<void> folhaEstudos(BuildContext context) => abrirFolha(context, 'Os estudos por trás', (c, _) => [
      for (final (i, (t, q, fonte, url)) in estudos.indexed) ...[
        if (i > 0) const Divider(height: 24, color: NBColors.linha),
        Text(t, style: forte),
        Text(q, style: NBText.corpo),
        Text(fonte, style: apoio),
        Align(alignment: Alignment.centerLeft, child: TextButton(onPressed: () => abrirEndereco(url), child: const Text('Abrir o estudo'))),
      ],
      BotaoLargo('Fechar', onTap: () => Navigator.pop(c)),
    ]);

/// Parte protegida por dor no treino: a pessoa diz quando passou.
class CartaoProtegido extends ConsumerWidget {
  const CartaoProtegido(this.m, {super.key});
  final MeuTreino m;

  @override
  Widget build(BuildContext context, WidgetRef ref) => m.perfil.protege.isEmpty
      ? const SizedBox.shrink()
      : CartaoCuidar(titulo: 'O que estou protegendo', filhos: [
          for (final (i, k) in m.perfil.protege.indexed)
            Linha(regioes[k]?.$1 ?? k, texto: 'Doeu em um treino.', traco: i > 0, fim: TextButton(onPressed: () => ref.passouADor(m, k), child: const Text('Já passou'))),
          Text('Se a dor continuar forte, procure um médico.', style: apoio),
        ]);
}
