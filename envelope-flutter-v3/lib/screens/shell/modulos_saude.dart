import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../cuidar/alimentacao/alimentacao_screen.dart';
import '../cuidar/jejum/jejum_screen.dart';
import 'abas_modulos.dart';

export 'abas_modulos.dart';

/// Alimentação e jejum: duas partes do mesmo módulo. Sempre o da própria pessoa.
class AlimentacaoShell extends ConsumerWidget {
  const AlimentacaoShell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      ref.watch(abaAlimentacaoProvider) == abaJejum ? const JejumScreen() : const AlimentacaoScreen();
}
