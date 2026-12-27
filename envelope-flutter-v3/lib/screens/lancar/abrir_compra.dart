import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/ajudas_provider.dart';
import '../../core/providers/mes_provider.dart';
import '../../ui/components/nb_components.dart' show abrirSheet;
import '../cuidar/pecas/tela_simples.dart' show abrirTela;
import 'despesa_passos.dart';
import 'sheet_compra.dart';

/// Troca a folha aberta pelo registro de compra, do jeito que a pessoa
/// escolheu: uma pergunta por vez ou tudo em uma tela só.
void trocarPorCompra(BuildContext folha, WidgetRef ref, {String? envelopeInicial}) {
  // A compra é gravada com a data de hoje: as contas mostram o mês de hoje.
  ref.read(mesAtualProvider.notifier).state = DateTime.now().toIso8601String().substring(0, 7);
  final passos = ref.read(ajudasProvider).passoAPasso('lancar');
  final nav = Navigator.of(folha)..pop();
  if (passos) {
    abrirTela(nav.context, DespesaPassos(envelopeInicial: envelopeInicial));
  } else {
    abrirSheet(nav.context, SheetCompra(envelopeInicial: envelopeInicial));
  }
}
