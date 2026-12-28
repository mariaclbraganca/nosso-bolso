import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/cuidar/alimentos.dart';
import '../../../core/cuidar/exames.dart';
import '../../../core/cuidar/metas_exames.dart';
import '../../../core/providers/comida_provider.dart';
import '../../../ui/theme/nb_theme.dart';
import '../pecas/folha.dart';
import '../pecas/linhas.dart';
import '../pecas/pecas.dart';
import '../pecas/raposa_tela.dart';
import 'exames_metas.dart';
import 'guardar_comida.dart';
import 'navegacao.dart';

double? _ler(String t) => double.tryParse(t.trim().replaceAll(',', '.'));

/// A meta de um exame: a dos estudos, a da pessoa, ou nenhuma.
class MetaDoExame extends ConsumerWidget {
  const MetaDoExame(this.m, {super.key});
  final MinhaComida m;

  Future<void> _guardar(WidgetRef ref, String k, Meta? nova) => mudarComida(ref, {
        'metas': {for (final e in m.metas.metas.entries) if (e.key != k) e.key: e.value.json, if (nova != null) k: nova.json},
      });

  Future<void> _escolher(BuildContext context, WidgetRef ref, String k) async {
    final atual = m.metas.metas[k], x = marcadores[k]!;
    final de = TextEditingController(text: atual == null ? '' : numero(atual.de)), ate = TextEditingController(text: atual?.ate == null ? '' : numero(atual!.ate!));
    var medico = atual?.medico ?? false;
    String? erro;
    Widget campo(TextEditingController c, String t) => Expanded(
        child: TextField(controller: c, maxLength: 6, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: InputDecoration(labelText: t, counterText: '')));
    final nova = await abrirFolha<Meta>(context, 'Minha meta de ${x.nome}', (c, mudar) => [
          Text('Entre quais números você quer ficar, em ${x.unidade}?', style: NBText.corpo),
          const SizedBox(height: 10),
          Row(children: [campo(de, 'De'), const SizedBox(width: 12), campo(ate, 'Até')]),
          Chave('Foi o médico que definiu', 'Ligue só se ele falou estes números.', ligada: medico, onMudou: (v) => mudar(() => medico = v)),
          ErroFolha(erro),
          BotaoLargo('Guardar', tipo: TipoBotao.principal, onTap: () {
            final a = _ler(de.text), b = _ler(ate.text), e = erroDaMeta(k, a, b, medico: medico);
            e == null ? Navigator.pop(c, Meta(a!, b, minha: true, medico: medico)) : mudar(() => erro = e);
          }),
          BotaoLargo('Voltar', onTap: () => Navigator.pop(c)),
        ]);
    Future.delayed(const Duration(milliseconds: 400), () {
      de.dispose();
      ate.dispose();
    });
    if (nova != null) await _guardar(ref, k, nova);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final k = ref.watch(marcadorProvider), e = estudosDeMeta[k], x = m.metas;
    if (e == null || !x.pode) return const TopoComida('Minhas metas', para: TelaComida.exameMetas);
    final c = marcadores[k]!, r = x.resultado(k), meta = x.metas[k], estudo = Meta(e.de, e.ate);
    final comidas = [for (final a in c.alimentos) if (contem({a: 1}, m.eu.evita).isEmpty) m.casa.nome(a)];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TopoComida(c.nome, para: TelaComida.exameMetas),
      raposaNa('meta'),
      if (r != null)
        CartaoCuidar(titulo: 'Seu último exame', filhos: [
          Text('${numero(r.valor)} ${c.unidade}', style: NBText.secao),
          Text('${mesLongo(m.exames.quando(k)!)} · referência do laudo: ${r.referencia}', style: apoio),
          if (meta != null) ...[const SizedBox(height: 6), Text(x.frase(k), style: NBText.corpo), SeloMeta(x.lugar(k))],
        ]),
      CartaoCuidar(titulo: 'O que os estudos dizem', filhos: [
        Text(estudo.faixa, style: NBText.secao),
        Padding(padding: const EdgeInsets.only(top: 6, bottom: 8), child: Align(alignment: Alignment.centerLeft, child: Etiqueta(e.forca))),
        Text(e.porque, style: NBText.corpo),
        Padding(padding: const EdgeInsets.only(top: 6), child: Text('Fonte: ${e.fonte}.', style: apoio)),
        if (meta == null || meta.minha) BotaoLargo('Usar esta meta', tipo: TipoBotao.principal, onTap: () => _guardar(ref, k, estudo)),
      ]),
      CartaoCuidar(titulo: 'Sua meta', filhos: [
        Text(meta == null ? 'Nenhuma por enquanto.' : '${meta.faixa} ${c.unidade}, ${meta.medico ? 'definida pelo médico' : meta.minha ? 'escolhida por você' : 'a dos estudos'}.', style: NBText.corpo),
        if (meta != null && meta.minha && !meta.medico && e.ate != null && meta.ate! > e.ate!) Padding(padding: const EdgeInsets.only(top: 6), child: Text(e.aviso, style: apoio)),
        BotaoLargo('Escolher outros números', onTap: () => _escolher(context, ref, k)),
        if (meta != null) LinkCuidar('Tirar a meta', onTap: () => _guardar(ref, k, null)),
      ]),
      if (x.lugar(k) == Lugar.abaixo)
        CartaoCuidar(titulo: 'Como chegar', filhos: [
          if (comidas.isNotEmpty) Text('Na comida, ajudam: ${junta(comidas)}.', style: NBText.corpo),
          if (c.nota.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text(c.nota, style: apoio)),
          Padding(padding: const EdgeInsets.only(top: 6), child: Text('Suplemento e dose, só com o médico ou nutricionista. Leve esta tela à consulta.', style: NBText.corpo)),
        ]),
    ]);
  }
}
