import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/cuidar/alimentos.dart' show junta;
import '../../../core/cuidar/exames.dart';
import '../../../core/cuidar/nutrientes.dart';
import '../../../core/cuidar/nutrientes_prato.dart';
import '../../../core/providers/comida_provider.dart';
import '../../../ui/theme/nb_theme.dart';
import '../pecas/icone.dart';
import '../pecas/linhas.dart';
import '../pecas/pecas.dart';
import '../pecas/raposa_tela.dart';
import 'navegacao.dart';

final nutrienteProvider = StateProvider<String>((_) => 'calcio');

/// As 13 vitaminas e os 14 minerais, com o que apareceu pouco no alto.
class NutrientesTela extends ConsumerWidget {
  const NutrientesTela(this.m, {super.key});
  final MinhaComida m;

  Widget _lista(WidgetRef ref, String titulo, String explica, Iterable<String> l) => CartaoCuidar(titulo: titulo, filhos: [
        if (explica.isNotEmpty) Text(explica, style: apoio),
        for (final (n, k) in l.indexed)
          DecoratedBox(
            decoration: BoxDecoration(border: n == 0 ? null : const Border(top: BorderSide(color: NBColors.linha))),
            child: InkWell(
              onTap: () {
                ref.read(nutrienteProvider.notifier).state = k;
                ref.irComida(TelaComida.nutriente);
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(nutrientes[k]!.nome, style: forte),
                      Text(nutrientes[k]!.faz, style: apoio),
                    ]),
                  ),
                  const SizedBox(width: 6),
                  const Icone('vai', cor: NBColors.tintaSuave),
                ]),
              ),
            ),
          ),
      ]);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dias = m.semana.where((d) => m.refeicoesDe(d).isNotEmpty).length, pausa = m.eu.freio.isNotEmpty ? m.eu.freio : m.exames.pausa;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const TopoComida('Vitaminas e minerais', para: TelaComida.meu),
      raposaNa('nutrientes', texto: pausa.isEmpty ? null : pausa),
      if (m.pouco.isNotEmpty)
        _lista(ref, 'Apareceram pouco na sua semana', 'Pelas refeições que você registrou em $dias dias. Já estou usando nas suas ideias.', nutrientes.keys.where(m.pouco.contains))
      else if (pausa.isEmpty)
        CartaoCuidar(titulo: 'Sua semana', filhos: [
          Text(dias < diasParaComparar ? 'Registre refeições em $diasParaComparar dias e eu mostro o que apareceu pouco.' : 'Nada apareceu pouco nesta semana. Que prato colorido!', style: NBText.corpo),
        ]),
      _lista(ref, 'As 13 vitaminas', '', nutrientes.keys.where((k) => nutrientes[k]!.vitamina)),
      _lista(ref, 'Os 14 minerais', '', nutrientes.keys.where((k) => !nutrientes[k]!.vitamina)),
      Text('Suplemento, só com o médico ou nutricionista. Comida variada vem primeiro.', textAlign: TextAlign.center, style: apoio),
    ]);
  }
}

class UmNutriente extends ConsumerWidget {
  const UmNutriente(this.m, {super.key});
  final MinhaComida m;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final k = ref.watch(nutrienteProvider), n = nutrientes[k]!, l = comidasPara(k, m.eu.evita), casa = m.casa.situacao;
    final tem = [for (final e in l.entries) if (temEmCasaDe(e.key, casa)) e.value.toLowerCase()];
    final r = m.exames.ultimo?.itens[n.marcador];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TopoComida(n.nome, para: TelaComida.nutrientes),
      raposaNa('nutriente', texto: m.pouco.contains(k) ? 'Apareceu pouco na sua semana. Veja o que pôr no prato.' : null),
      CartaoCuidar(titulo: 'Para que serve', filhos: [Text(n.faz, style: NBText.corpo)]),
      CartaoCuidar(titulo: 'Onde tem', filhos: [
        if (l.isNotEmpty) Text('${l.values.first}${l.length == 1 ? '' : l.length == 2 ? ' e ' : ', '}${junta([for (final x in l.values.skip(1)) x.toLowerCase()])}.', style: NBText.corpo),
        if (n.fora.isNotEmpty) Text('${l.isEmpty ? 'Vem de' : 'Também em'}: ${n.fora}.', style: NBText.corpo),
        if (tem.isNotEmpty) ...[const SizedBox(height: 8), Destaque('Na sua casa agora', filho: Text('${junta(tem)}.', style: NBText.corpo))],
        if (m.eu.evita.isNotEmpty && l.length < n.comidas.length) Text('Tirei o que você evita.', style: apoio),
      ]),
      if (n.demais.isNotEmpty) CartaoCuidar(titulo: 'Quando sobra', cor: NBColors.ambarClaro, filhos: [Text(n.demais, style: NBText.corpo)]),
      CartaoCuidar(titulo: 'E o exame de sangue?', filhos: [
        Text(n.exame.texto, style: NBText.corpo),
        if (r != null) ...[
          Text('Seu último: ${numero(r.valor)} ${marcadores[n.marcador]!.unidade}, de ${mesLongo(m.exames.quando(n.marcador!)!)}.', style: forte),
          BotaoLargo('Ver este exame', onTap: () {
            ref.read(marcadorProvider.notifier).state = n.marcador!;
            ref.irComida(TelaComida.exameDetalhe);
          }),
        ],
      ]),
      Text('Suplemento, só com o médico ou nutricionista.', textAlign: TextAlign.center, style: apoio),
    ]);
  }
}
