import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/cuidar/comparar_exames.dart';
import '../../../core/cuidar/exames.dart';
import '../../../core/providers/comida_provider.dart';
import '../../../ui/unicorn/unicorn.dart';
import '../pecas/linhas.dart';
import '../pecas/pecas.dart';
import '../pecas/raposa_tela.dart';
import 'exames_acoes.dart';
import 'exames_comida.dart' show SeloExame;
import 'navegacao.dart';

/// O que esta coleta trouxe: o que mudou, o que é novo e o que não veio.
class CompararExame extends ConsumerWidget {
  const CompararExame(this.m, {super.key});
  final MinhaComida m;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(coletaProvider), x = data == null ? null : ColetaComparada(m.exames, data), c = x?.coleta;
    if (x == null || c == null) return const TopoComida('Comparação', para: TelaComida.exames);
    String valor(String k, Resultado r) => '${numero(r.valor)} ${marcadores[k]!.unidade}';
    String novo(String k) => x.depois(k) == null ? '' : ' Já tem um mais novo, de ${diaCompleto(x.depois(k)!.$1)}: ${valor(k, x.depois(k)!.$2)}.';
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TopoComida('Coleta de ${diaCompleto(c.data)}', para: TelaComida.exames),
      raposaNa('comparar', texto: x.fala, humor: UnicornMood.love),
      if (x.comparados.isNotEmpty)
        CartaoCuidar(titulo: 'Comparado com o anterior', filhos: [
          for (final (i, k) in x.comparados.indexed) ...[
            Linha('${marcadores[k]!.nome}: ${valor(k, c.itens[k]!)}',
                traco: i > 0, texto: '${x.frase(k)} Antes, em ${diaCompleto(x.antes(k)!.$1)}: ${valor(k, x.antes(k)!.$2)}.${novo(k)}'),
            Align(alignment: Alignment.centerLeft, child: Padding(padding: const EdgeInsets.only(bottom: 10), child: SeloExame(c.itens[k]!.estado))),
          ],
        ]),
      if (x.primeiros.isNotEmpty)
        CartaoCuidar(titulo: 'Primeiro registro', filhos: [
          Text('Ainda não havia resultado mais antigo destes.', style: apoio),
          for (final (i, k) in x.primeiros.indexed) ...[
            Linha('${marcadores[k]!.nome}: ${valor(k, c.itens[k]!)}', traco: i > 0, texto: novo(k).isEmpty ? null : novo(k).trim()),
            Align(alignment: Alignment.centerLeft, child: Padding(padding: const EdgeInsets.only(bottom: 10), child: SeloExame(c.itens[k]!.estado))),
          ],
        ]),
      if (x.naoVieram.isNotEmpty)
        CartaoCuidar(titulo: 'Não vieram neste laudo', filhos: [
          Text('Continua valendo o último registro de cada um.', style: apoio),
          for (final (i, k) in x.naoVieram.indexed)
            Linha('${marcadores[k]!.nome}: ${valor(k, m.exames.ultimo!.itens[k]!)}', traco: i > 0, texto: 'De ${diaCompleto(m.exames.quando(k)!)}.'),
        ]),
      BotaoLargo('Ver todos os exames', tipo: TipoBotao.principal, onTap: () => ref.irComida(TelaComida.exames)),
      BotaoLargo('Subir outro exame', onTap: () => novoExame(context, ref)),
    ]);
  }
}
