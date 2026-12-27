import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/providers/ajuda_provider.dart';
import '../../../../core/providers/comida_provider.dart';
import '../../pecas/linhas.dart';
import '../../pecas/pecas.dart';
import '../guardar_comida.dart' show mudarComida;
import '../navegacao.dart';
import 'guia.dart';

/// Voz, som, figura e aviso: cada pessoa liga o que ajuda.
class ComoAjudo extends ConsumerWidget {
  const ComoAjudo(this.m, {super.key});
  final MinhaComida m;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const TopoDespensa('Como eu ajudo você'),
        const GuiaRaposa('Ligue o que ajuda. Desligue o que incomoda. Só vale para você.'),
        CartaoCuidar(filhos: [
          for (final MapEntry(key: k, value: (nome, texto)) in ajudas.entries)
            Chave(nome, '$texto. ${m.ajuda(k) ? 'Ligado' : 'Desligado'}', ligada: m.ajuda(k), onMudou: (v) => mudarComida(ref, m.comAjuda({k: v}))),
        ]),
        if (m.ajuda('aviso'))
          CartaoCuidar(titulo: 'Que horas eu aviso?', filhos: [
            Fichas({for (final h in horasDeAviso) h: h.startsWith('0') ? h.substring(1) : h}, marcadas: [m.horaDoAviso], onTap: (h) => mudarComida(ref, m.comAjuda({'hora': h}))),
          ]),
        BotaoLargo('Pronto', tipo: TipoBotao.principal, onTap: () => ref.irComida(TelaComida.despensa)),
      ]);
}
