import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/cuidar/alimentos.dart';
import '../../../core/cuidar/comida_lida.dart';
import '../../../core/cuidar/cupom_comida.dart';
import '../../../core/providers/comida_provider.dart';
import '../../../core/providers/ref_firme.dart';
import '../../../ui/theme/nb_theme.dart';
import '../jejum/folhas_dia.dart' show grade3;
import '../pecas/linhas.dart';
import '../pecas/pecas.dart';
import '../pecas/raposa_tela.dart';
import 'despensa/ingredientes.dart' show CaixaMarcada;
import 'entradas_comida.dart';
import 'ler_comida.dart';
import 'linha_gramas.dart' show perguntarGramas;
import 'navegacao.dart';

/// O cupom que acabou de ser lido, antes de a pessoa dizer o que comeu.
final cupomPratoProvider = StateProvider<CupomComida?>((_) => null);

/// Em pedaços que cabem na leitura: ela aceita até 300 letras por vez.
List<List<ItemCupom>> _partes(List<ItemCupom> itens, double parte) {
  final r = <List<ItemCupom>>[];
  var letras = 0;
  for (final i in itens) {
    final n = i.frase(parte).length + 2;
    if (r.isEmpty || letras + n > 280) {
      r.add([]);
      letras = 0;
    }
    r.last.add(i);
    letras += n;
  }
  return r;
}

Future<Leitura> _lerItens(WidgetRef ref, List<ItemCupom> itens, double parte) async {
  final lidas = <ComidaLida>[];
  var semIA = false;
  for (final l in _partes(itens, parte)) {
    final r = await lerComida(ref, l.map((i) => i.frase(parte)).join(', '));
    if (r.lidas.isEmpty) semIA = true;
    lidas.addAll(r.lidas.isEmpty ? [for (final i in l) i.sozinho(parte)] : comPesoDoCupom(r.lidas, l, parte));
  }
  return (lidas: lidas, itens: const <String, double>{}, nao: const <String>[], semIA: semIA);
}

/// O peso está no papel: a pessoa só diz o que comeu, e quanto.
class CupomPrato extends ConsumerStatefulWidget {
  const CupomPrato(this.m, this.cupom, {super.key});
  final MinhaComida m;
  final CupomComida cupom;

  @override
  ConsumerState<CupomPrato> createState() => _CupomPratoState();
}

class _CupomPratoState extends ConsumerState<CupomPrato> {
  final _marcados = <int>{};
  var _lendo = false;

  Future<void> _seguir(List<ItemCupom> itens, [double parte = 1]) async {
    if (_lendo) return;
    setState(() => _lendo = true);
    final firme = ref.firme, r = await _lerItens(firme, itens, parte);
    // Voltou enquanto lia: a pessoa desistiu deste cupom.
    if (!mounted) return;
    await colocarNoPrato(context, firme, r);
    if (mounted) setState(() => _lendo = false);
  }

  Future<void> _outra(ItemCupom i) async {
    final g = await perguntarGramas(context, i.nome, i.comido(1) ?? 100, ajuda: 'No cupom está ${i.peso}. Escreva só o que você comeu.', rotulo: 'Quanto você comeu');
    if (g != null && mounted) await _seguir([ItemCupom(i.nome, gramas: g, ml: i.ml)]);
  }

  @override
  Widget build(BuildContext context) => widget.cupom.itens.length == 1 ? _um(widget.cupom.itens.single) : _varios();

  Widget get _espera => const Padding(
      padding: EdgeInsets.symmetric(vertical: 12),
      child: Column(children: [LinearProgressIndicator(color: NBColors.verde, backgroundColor: NBColors.afundado), SizedBox(height: 8), Text('Vendo as calorias...')]));

  Widget get _refeicao {
    final p = ref.watch(pratoProvider), c = widget.cupom, agora = DateTime.now(), d = c.data;
    return CartaoCuidar(titulo: 'Em qual refeição?', filhos: [
      Text(
          !c.deHoje(agora)
              ? 'O cupom é de ${d!.day}/${d.month}, mas a refeição entra no dia de hoje.'
              : c.refeicao(agora) == null ? 'Escolha a refeição.' : 'Escolhi pela hora do cupom. Pode trocar.',
          style: apoio),
      const SizedBox(height: 8),
      grade3([
        for (final q in refeicoes)
          Opcao(q.split(' ').first, marcada: q == p?.qual, onTap: () => ref.read(pratoProvider.notifier).state = p?.copia(qual: q) ?? Prato(qual: q, doCupom: true)),
      ], colunas: MediaQuery.textScalerOf(context).scale(1) > 1.2 ? 2 : 4),
    ]);
  }

  Widget _um(ItemCupom i) {
    final semNumeros = widget.m.eu.semCalorias, tudo = i.comido(1), metade = i.comido(.5), hora = widget.cupom.hora, u = i.ml ? 'ml' : 'g';
    String botao(String nome, int? g) => g == null || semNumeros ? nome : '$nome: $g $u';
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const TopoComida('Li o seu cupom', para: TelaComida.registrar),
      raposaNa('cupom', texto: 'Achei ${i.nome}${semNumeros ? '' : ', ${i.peso}'}. ${i.muito ? 'Quanto você comeu?' : 'Você comeu tudo?'}'),
      _refeicao,
      CartaoCuidar(titulo: i.titulo, filhos: [
        if (!semNumeros) Text('No cupom: ${i.peso}${hora.isEmpty ? '' : ', às $hora'}', style: apoio),
        if (_lendo)
          _espera
        else ...[
          if (i.muito) BotaoLargo('Comi uma porção', tipo: TipoBotao.principal, onTap: () => _seguir([i])) else ...[
            ToqueAqui.botao('cupom', child: BotaoLargo(botao('Comi tudo', tudo), tipo: TipoBotao.principal, onTap: () => _seguir([i]))),
            BotaoLargo(botao('Comi metade', metade), onTap: () => _seguir([i], .5)),
          ],
          if (!semNumeros) BotaoLargo('Comi outra quantidade', onTap: () => _outra(i)),
        ],
      ]),
      Text('Não entra na despensa: é o que você comeu fora.', textAlign: TextAlign.center, style: apoio),
    ]);
  }

  Widget _varios() {
    final c = widget.cupom, n = _marcados.length;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const TopoComida('O que você comeu agora?', para: TelaComida.registrar),
      raposaNa('cupomVarios', texto: 'O cupom tem ${c.itens.length} coisas. Marque só o que você comeu agora.'),
      CartaoCuidar(filhos: [
        for (final (i, x) in c.itens.indexed)
          Semantics(
            checked: _marcados.contains(i),
            child: Linha(x.titulo,
                traco: i > 0, texto: widget.m.eu.semCalorias ? null : x.peso, inicio: CaixaMarcada(_marcados.contains(i)),
                onTap: _lendo ? null : () => setState(() => _marcados.contains(i) ? _marcados.remove(i) : _marcados.add(i))),
          ),
      ]),
      if (c.fora.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 12), child: Text('Deixei de fora, porque não é comida: ${junta(c.fora).toLowerCase()}.', style: apoio)),
      _refeicao,
      if (_lendo) _espera else BotaoLargo(n == 0 ? 'Marque o que comeu' : 'Continuar com $n', tipo: TipoBotao.principal, onTap: n == 0 ? null : () => _seguir([for (final (i, x) in c.itens.indexed) if (_marcados.contains(i)) x])),
      const SizedBox(height: 8),
      Text('O que ficar sem marcar não entra na refeição nem na despensa.', textAlign: TextAlign.center, style: apoio),
    ]);
  }
}

/// A foto não deu para ler: três jeitos de continuar, sem perder a foto.
class FotoCaiu extends ConsumerWidget {
  const FotoCaiu({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const TopoComida('Não consegui ler', para: TelaComida.registrar),
        raposaNa('fotoCaiu'),
        ToqueAqui.botao('fotoCaiu', child: BotaoLargo('Fotografar de novo', tipo: TipoBotao.principal, onTap: () => fotografarPrato(context, ref))),
        BotaoLargo('Escrever o que comi', onTap: () => escreverPrato(context, ref)),
        BotaoLargo('Montar tocando nos alimentos', onTap: () => ref.irComida(TelaComida.prato)),
        const SizedBox(height: 14),
        CartaoCuidar(titulo: 'Para a foto sair boa', filhos: [Text('Prato visto de cima, ou cupom esticado, com luz e a parte dos produtos inteira na foto.', style: NBText.corpo)]),
      ]);
}
