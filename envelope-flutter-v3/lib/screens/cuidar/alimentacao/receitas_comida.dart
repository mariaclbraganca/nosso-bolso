import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/ref_firme.dart';
import '../../../core/cuidar/alimentos.dart';
import '../../../core/cuidar/cardapio.dart';
import '../../../core/cuidar/cardapio_textos.dart';
import '../../../core/providers/casa_provider.dart';
import '../../../core/providers/comida_provider.dart';
import '../../../ui/theme/nb_theme.dart';
import '../../../ui/unicorn/unicorn.dart';
import '../pecas/linhas.dart';
import '../pecas/pecas.dart';
import '../pecas/raposa_tela.dart';
import 'ideia_comida.dart';
import 'navegacao.dart';
import 'receita_nova.dart';
import 'refeicoes_hoje.dart' show confirmar;

class SeloReceita extends StatelessWidget {
  const SeloReceita(this.quando, this.texto, {super.key});
  final Quando quando;
  final String texto;

  @override
  Widget build(BuildContext context) {
    final (fundo, cor) = switch (quando) {
      Quando.hoje => (NBColors.verdeClaro, NBColors.verdeProfundo),
      Quando.depois => (NBColors.lavandaClara, CorCuidar.lavandaTexto),
      _ => (NBColors.ambarClaro, NBColors.ambarTexto),
    };
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 6),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(color: fundo, borderRadius: BorderRadius.circular(12)),
        child: Text(texto, style: NBText.rotulo.copyWith(fontSize: 14, color: cor)),
      ),
    );
  }
}

String _dados(Receita r) => '${r.casa!.por.isEmpty ? '' : 'De ${r.casa!.por} · '}${r.minutos} min · rende ${r.casa!.serve}';

/// O caderno da família, com a hora de cada receita para quem está olhando.
class ReceitasComida extends ConsumerWidget {
  const ReceitasComida(this.m, {super.key});
  final MinhaComida m;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = [for (final r in m.caderno) (r, quandoFazer(m.momento, r))]..sort((a, b) => a.$2.quando.index.compareTo(b.$2.quando.index));
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TopoComida('Nossas receitas', fim: BotaoRedondo('mais', dica: 'Nova receita', cor: NBColors.verdeClaro, frente: NBColors.verdeProfundo, onTap: () => novaReceita(context, ref))),
      raposaNa('receitas', texto: l.isEmpty ? 'Qual receita de vocês merece ficar guardada? Toque em “Guardar uma receita”.' : null, humor: UnicornMood.celebrate),
      for (final (r, q) in l)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Material(
            color: NBColors.cartao,
            borderRadius: BorderRadius.circular(20),
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => verReceita(ref, r),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Text(r.nome, style: grande),
                  Text(_dados(r), style: apoio),
                  SeloReceita(q.quando, q.selo),
                  Text(q.texto, style: apoio),
                ]),
              ),
            ),
          ),
        ),
      ToqueAqui.botao('receitas', child: BotaoLargo('Guardar uma receita', tipo: TipoBotao.principal, onTap: () => novaReceita(context, ref))),
      const SizedBox(height: 8),
      Text('O caderno é da casa toda. A indicação de quando fazer é só sua.', textAlign: TextAlign.center, style: apoio),
    ]);
  }
}

class ReceitaAberta extends ConsumerWidget {
  const ReceitaAberta(this.m, this.r, {super.key});
  final MinhaComida m;
  final Receita r;

  Future<void> _apagar(BuildContext context, WidgetRef ref) async {
    ref = ref.firme;
    if (!await confirmar(context, 'Apagar esta receita?', 'Ela some do caderno de toda a família.', 'Apagar')) return;
    ref.irComida(TelaComida.receitas);
    await tentar(() => ref.read(receitasProvider.notifier).apagar(r.casa!.chave));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = r.casa!, q = quandoFazer(m.momento, r), atencao = q.quando == Quando.atencao;
    final outros = [
      for (final p in m.casa.restricoes)
        if (contem(r.itens, [for (final e in (p['evita'] as List?) ?? const []) '$e']) case final x when x.isNotEmpty)
          '${p['nome']} não come ${junta([for (final e in x) restricoes[e]!.toLowerCase()])}',
    ];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TopoComida(r.nome, para: voltaParaPlano(TelaComida.receita, ref.watch(veioDoPlanoProvider)) ?? TelaComida.receitas, fim: BotaoRedondo('lapis', dica: 'Editar receita', onTap: () => editarReceita(ref, r))),
      Text('${_dados(r)} ${c.serve == 1 ? 'pessoa' : 'pessoas'}${c.feita == 0 ? '' : ' · feita ${c.feita} ${c.feita == 1 ? 'vez' : 'vezes'}'}', style: apoio),
      const SizedBox(height: 10),
      CartaoCuidar(filhos: [
        SeloReceita(q.quando, q.selo),
        Text(q.texto, style: NBText.corpo),
        if (!atencao) MeuPrato(m, r),
      ]),
      if (outros.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 12), child: Text('Atenção na mesa: ${junta(outros)}.', style: apoio)),
      CartaoCuidar(titulo: 'Ingredientes', filhos: [
        Pontos([for (final l in c.ingredientes.split('\n')) if (l.trim().isNotEmpty) l.trim()]),
        const SizedBox(height: 12),
        Text('Como fazer', style: NBText.secao),
        const SizedBox(height: 4),
        r.passos.isEmpty ? Text('Sem modo de preparo anotado.', style: NBText.corpo) : Pontos(r.passos, numerados: true),
        if (c.nota.isNotEmpty) Destaque('Para lembrar', filho: Text(c.nota, style: NBText.corpo)),
      ]),
      if (!m.emJejum && !atencao && r.itens.isNotEmpty) BotaoLargo('Fizemos esta', tipo: TipoBotao.principal, onTap: () => comiReceita(ref, m, r)),
      LinkCuidar('Apagar receita', onTap: () => _apagar(context, ref)),
    ]);
  }
}
