import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show MissingPluginException, PlatformException;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import '../../../core/providers/ref_firme.dart';
import '../../../core/cuidar/alimentos.dart' show junta;
import '../../../core/cuidar/anamnese.dart';
import '../../../core/cuidar/exames.dart';
import '../../../core/cuidar/laudo_texto.dart';
import '../../../core/cuidar/pdf_texto.dart';
import '../../../core/providers/casa_provider.dart';
import '../../../core/providers/comida_provider.dart';
import '../../../core/services/aparelho_cuidar.dart';
import '../../../ui/theme/nb_theme.dart';
import '../../sheets/comum.dart' show avisar;
import '../jejum/folhas_dia.dart' show grade3;
import '../pecas/folha.dart';
import '../pecas/linhas.dart';
import '../pecas/pecas.dart';
import 'guardar_comida.dart';
import 'navegacao.dart';
import 'refeicoes_hoje.dart' show confirmar;

/// PDF do laboratório ou os números do papel, digitados.
class EntradasExame extends ConsumerWidget {
  const EntradasExame({super.key, this.antes});
  final VoidCallback? antes;

  @override
  Widget build(BuildContext context, WidgetRef ref) => BotoesIcone([
        ('dia', 'Abrir o PDF', () {
          antes?.call();
          abrirLaudo(ref);
        }),
        ('lapis', 'Digitar', () {
          antes?.call();
          _digitar(ref);
        }),
      ]);
}

void _digitar(WidgetRef ref) {
  ref.read(exameLidoProvider.notifier).state = const ExameLido(null, {});
  ref.irComida(TelaComida.exameConferir);
}

Future<void> novoExame(BuildContext context, WidgetRef ref) => abrirFolha(context, 'Novo exame', (c, _) => [
      Text('O PDF do laboratório costuma ser lido com precisão. Se só tem o papel, digite os números.', style: NBText.corpo),
      const SizedBox(height: 10),
      ColoredBox(color: CorCuidar.neutro, child: EntradasExame(antes: () => Navigator.pop(c))),
      BotaoLargo('Fechar', onTap: () => Navigator.pop(c)),
    ]);

Future<void> abrirLaudo(WidgetRef ref) async {
  ref = ref.firme;
  try {
    final b = await ref.read(aparelhoProvider).abrirPdf();
    if (b == null) return;
    ref.irComida(TelaComida.exameLendo);
    await Future<void>.delayed(const Duration(milliseconds: 60)); // deixa a tela aparecer
    final l = lerLaudo(textoDoPdf(b), DateTime.now());
    if (ref.read(telaComidaProvider) != TelaComida.exameLendo) return;
    if (l.itens.isEmpty) {
      avisar('Não achei resultados neste PDF. Pode ser uma imagem: digite os números.', erro: true);
      return _digitar(ref);
    }
    ref.read(exameLidoProvider.notifier).state = ExameLido(l.data, l.itens, duvidas: l.duvidas);
    ref.irComida(TelaComida.exameConferir);
  } on PdfProtegido {
    _falhou(ref, 'Este PDF tem senha. Digite os números, por enquanto.');
  } on MissingPluginException {
    _falhou(ref, 'Abrir o PDF funciona só no celular.');
  } on PlatformException catch (e) {
    _falhou(ref, e.message ?? 'Não consegui abrir este arquivo.');
  } catch (_) {
    _falhou(ref, 'Não consegui ler este arquivo. Digite os números, por enquanto.');
  }
}

void _falhou(WidgetRef ref, String motivo) {
  avisar(motivo, erro: true);
  if (ref.read(telaComidaProvider) == TelaComida.exameLendo) ref.irComida(TelaComida.exames);
}

Future<void> examesGuardados(BuildContext context, WidgetRef ref) async {
  ref = ref.firme;
  final lista = [...ref.read(examesProvider).valueOrNull ?? const <Exame>[]]..sort((a, b) => b.data.compareTo(a.data));
  final apagar = await abrirFolha<Exame>(context, 'Exames guardados', (c, _) => [
        for (final (k, e) in lista.indexed)
          Linha(mesLongo(e.data),
              traco: k > 0, texto: '${e.itens.length} ${e.itens.length == 1 ? 'resultado' : 'resultados'}', fim: TextButton(onPressed: () => Navigator.pop(c, e), child: const Text('Apagar'))),
        BotaoLargo('Fechar', onTap: () => Navigator.pop(c)),
      ]);
  if (apagar == null || !context.mounted) return;
  if (!await confirmar(context, 'Apagar o exame de ${mesLongo(apagar.data)}?', 'Os números somem de vez e a sugestão deixa de usá-los.', 'Apagar')) return;
  await tentar(() => ref.read(examesProvider.notifier).apagar(apagar));
}

Future<void> quandoRepetir(BuildContext context, WidgetRef ref, MinhaComida m) => abrirFolha(context, 'Quando repetir?', (c, _) => [
      Text('Quem decide é o médico. Eu só lembro.', style: NBText.corpo),
      const SizedBox(height: 10),
      grade3([
        for (final n in const [3, 6, 12])
          Opcao('$n meses', marcada: m.lembreteExame == n, onTap: () {
            Navigator.pop(c);
            mudarComida(ref, {'lembrete_exame': n});
          }),
      ]),
      if (m.lembreteExame != null)
        LinkCuidar('Tirar o lembrete', onTap: () {
          Navigator.pop(c);
          mudarComida(ref, {'lembrete_exame': null});
        }),
      BotaoLargo('Fechar', onTap: () => Navigator.pop(c)),
    ]);

/// O que levar à consulta, em frases curtas.
List<(String, String)> textoConsulta(MinhaComida m) {
  final x = m.exames, e = x.ultimo!, antes = x.lista.length > 1 ? x.lista[x.lista.length - 2] : null;
  String lista(Exame e) => junta([for (final k in e.fora()) '${marcadores[k]!.nome} ${numero(e.itens[k]!.valor)} ${marcadores[k]!.unidade}']);
  String ou(String t, String vazio) => t.isEmpty ? vazio : t;
  return [
    ('Fora da referência', ou(lista(e), 'nada')),
    if (antes != null) ('Em ${mesLongo(antes.data)}', ou(lista(antes), 'nada fora')),
    ('Sinto', ou(junta(nomes(sinais, m.eu.sente)).toLowerCase(), 'nada marcado')),
    ('Uso', ou(junta(nomes(remedios, m.eu.remedio)).toLowerCase(), m.eu.remedio.contains('nada') ? 'nenhum remédio ou suplemento' : 'não respondi')),
    ('Perguntar', 'qual a causa, se preciso de suplemento e quando repetir.'),
  ];
}

Future<void> resumoConsulta(BuildContext context, MinhaComida m) {
  final l = textoConsulta(m), quando = 'Exame de ${mesLongo(m.exames.ultimo!.data)}';
  return abrirFolha(context, 'Resumo para a consulta', (c, _) => [
        Text('Mostre na tela ou envie. Só sai do celular se você mandar.', style: apoio),
        const SizedBox(height: 8),
        Text(quando, style: forte),
        for (final (t, x) in l)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text.rich(TextSpan(style: NBText.corpo, children: [TextSpan(text: '$t: ', style: const TextStyle(fontWeight: FontWeight.w700)), TextSpan(text: x)])),
          ),
        BotaoLargo('Enviar', onTap: () => Share.share('$quando\n${[for (final (t, x) in l) '$t: $x'].join('\n')}')),
        BotaoLargo('Fechar', tipo: TipoBotao.principal, onTap: () => Navigator.pop(c)),
      ]);
}
