import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show FilteringTextInputFormatter, LengthLimitingTextInputFormatter;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/cuidar/alimentos.dart';
import '../../../core/cuidar/comida_lida.dart';
import '../../../core/providers/comida_provider.dart';
import '../../../core/providers/ref_firme.dart';
import '../../../core/services/cuidar_api_service.dart';
import '../../../ui/theme/nb_theme.dart';
import '../pecas/folha.dart';
import '../pecas/linhas.dart';
import '../pecas/pecas.dart';
import 'guardar_comida.dart';
import 'navegacao.dart';

/// O que se entendeu: pela IA ([lidas]) ou, sem ela, pelo próprio app.
typedef Leitura = ({List<ComidaLida> lidas, Itens itens, List<String> nao, bool semIA});

const _espera = Duration(seconds: 30);

/// A IA lê; se ela falhar ou demorar, o app lê o que conhece e diz o que não sabe.
Future<Leitura> lerComida(WidgetRef ref, String texto) async {
  var semIA = true;
  try {
    final r = await ref.read(cuidarApiProvider).lerTexto(texto.trim()).timeout(_espera);
    final l = ComidaLida.lista(r['itens']);
    if (r['leu'] == true && l.isNotEmpty) return (lidas: l, itens: const <String, double>{}, nao: const <String>[], semIA: false);
    semIA = r['leu'] != true;
  } catch (_) {/* sem internet ou sem IA */}
  final e = entender(texto);
  return (lidas: const <ComidaLida>[], itens: e.itens, nao: e.nao, semIA: semIA);
}

/// Pergunta só o que falta e abre o prato para conferir.
Future<void> colocarNoPrato(BuildContext context, WidgetRef ref, Leitura r) async {
  ref = ref.firme;
  final m = ref.read(minhaComidaProvider);
  final itens = {...r.itens}, pesados = <String>{}, contados = <String, double>{}, novos = <String, dynamic>{};
  String? aprendeu;
  for (final c in r.lidas) {
    final a = apelido(c.nome);
    var meu = m?.pesos[a];
    if (c.precisaPerguntar(meu) && m?.eu.semCalorias != true) {
      if (!context.mounted) return;
      meu = await perguntarTamanho(context, c);
      if (meu != null) {
        novos[a] = {'g': meu.g, 'b': meu.pesado};
        aprendeu = c.nome;
      }
    }
    final x = c.noPrato(meu);
    itens[x.k] = (itens[x.k] ?? 0) + x.v;
    x.pesado ? pesados.add(x.k) : pesados.remove(x.k);
    if (c.conta) contados[x.k] = c.quantidade ?? 1;
  }
  if (novos.isNotEmpty) guardarPesos(ref, novos);
  final p = ref.read(pratoProvider) ?? Prato(qual: refeicaoDaHora(DateTime.now().hour));
  final doCupom = p.doCupom && (p.itens.isNotEmpty || ref.read(telaComidaProvider) == TelaComida.cupomPrato);
  ref.read(pratoProvider.notifier).state = Prato(
      qual: p.qual, itens: {...p.itens, ...itens}, nao: r.nao, foto: p.foto, quem: p.quem, com: p.com, indice: p.indice, dia: p.dia,
      nome: p.itens.isEmpty && r.lidas.isNotEmpty ? nomeLido(r.lidas) : null, pesados: {...p.pesados.difference(itens.keys.toSet()), ...pesados}, contados: {...p.contados, ...contados}, semIA: r.semIA, aprendeu: aprendeu ?? p.aprendeu, doCupom: doCupom, hora: doCupom ? p.hora : '');
  ref.irComida(TelaComida.prato);
}

/// O peso de uma unidade, do jeito desta pessoa. Vale para as próximas vezes.
Future<void> guardarPesos(WidgetRef ref, Map<String, dynamic> novos) =>
    mudarComida(ref, {'pesos': {...?(ref.read(minhaComidaProvider)?.cuidar.secao('alimentacao')['pesos'] as Map?)?.cast<String, dynamic>(), ...novos}});

/// null quando a pessoa fecha sem responder: vale o tamanho do meio, só desta vez.
Future<PesoDeUm?> perguntarTamanho(BuildContext context, ComidaLida c) async {
  final q = c.quantidade ?? 1, varios = q > 1, campo = TextEditingController();
  String? erro;
  final r = await abrirFolha<PesoDeUm>(context, varios ? 'Cada um parece com qual?' : 'Parece com qual?', (f, mudar) {
    void pesei() {
      final g = int.tryParse(campo.text) ?? 0;
      if (g > 0 && g <= gramasMaximo) return Navigator.pop(f, (g: g / q, pesado: true));
      mudar(() => erro = 'Escreva um número de 1 a $gramasMaximo.');
    }

    return [
      Text('Entendi: ${c.rotulo.toLowerCase()}. Só não sei o tamanho. Pergunto uma vez e lembro nas próximas.', style: NBText.corpo),
      for (final (n, g) in c.tamanhos.indexed) BotaoLargo('${const ['Pequeno', 'Médio', 'Grande'][n]}: perto de $g g', onTap: () => Navigator.pop(f, (g: g.toDouble(), pesado: false))),
      const SizedBox(height: 16),
      Text(varios ? 'Sabe o peso? Escreva o total de todos juntos.' : 'Sabe o peso? Escreva aqui.', style: apoio),
      const SizedBox(height: 6),
      TextField(
        controller: campo,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(4)],
        decoration: const InputDecoration(labelText: 'Peso', suffixText: 'g'),
        onSubmitted: (_) => pesei(),
      ),
      ErroFolha(erro),
      BotaoLargo('Usar este peso', tipo: TipoBotao.principal, onTap: pesei),
    ];
  });
  WidgetsBinding.instance.addPostFrameCallback((_) => Future.delayed(const Duration(milliseconds: 400), campo.dispose));
  return r;
}
