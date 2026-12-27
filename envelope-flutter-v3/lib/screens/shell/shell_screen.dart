import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/services/app_navigator.dart';
import '../../core/services/notification_service.dart';
import '../cuidar/alimentacao/despensa/vigias.dart' show avisoDeComerProvider;
import '../cuidar/alimentacao/navegacao.dart';
import '../cuidar/exercicios/aviso_treino.dart';
import '../cuidar/exercicios/exercicios_screen.dart';
import '../lancar/lancar.dart';
import '../mente/mente_screen.dart';
import 'escolha_modulo_screen.dart';
import '../../core/providers/aviso_pode_gastar_provider.dart';
import '../../core/providers/sincronia_provider.dart';
import '../../ui/components/aviso_versao_nova.dart';
import 'financas_shell.dart';
import 'modulos_saude.dart';

export 'escolha_modulo_screen.dart';
enum Modulo { financas, alimentacao, exercicios, mente }

/// Módulo aberto (null = escolha do módulo, a tela inicial).
final moduloProvider = StateProvider<Modulo?>((ref) => null);

/// Aba de Finanças: Início, Extrato, Contas ou Planejar.
final abaFinancasProvider = StateProvider<int>((ref) => navHome);

class ShellScreen extends ConsumerStatefulWidget {
  const ShellScreen({super.key});

  @override
  ConsumerState<ShellScreen> createState() => _ShellScreenState();
}

class _ShellScreenState extends ConsumerState<ShellScreen> {
  @override
  void initState() {
    super.initState();
    registrarDestinos(_abrir);
    WidgetsBinding.instance.addPostFrameCallback((_) => NotificationService.abrirPeloAviso());
  }

  @override
  void dispose() {
    cancelarDestinos();
    super.dispose();
  }

  void _abrir(Destino d) {
    if (!mounted) return;
    void modulo(Modulo m) => ref.read(moduloProvider.notifier).state = m;
    void financas(int aba) {
      modulo(Modulo.financas);
      ref.read(abaFinancasProvider.notifier).state = aba;
    }

    switch (d) {
      case Destino.modulos:
        _voltar();
      case Destino.financas:
        financas(navHome);
      case Destino.envelopes:
        financas(navPlanos);
      case Destino.contas:
        financas(navContas);
      case Destino.extrato:
        financas(navExtrato);
      case Destino.compras:
        modulo(Modulo.financas);
        final ctx = navigatorKey.currentContext;
        if (ctx != null) abrirNovoLancamento(ctx);
      case Destino.alimentacao:
        modulo(Modulo.alimentacao);
        ref.read(abaAlimentacaoProvider.notifier).state = 0;
      case Destino.comer || Destino.cozinhar:
        modulo(Modulo.alimentacao);
        ref.read(abaAlimentacaoProvider.notifier).state = 0;
        ref.read(tipoComidaProvider.notifier).state = null;
        ref.read(trocaIdeiaProvider.notifier).state = 0;
        ref.irComida(d == Destino.comer ? TelaComida.comer : TelaComida.cozinhar);
      case Destino.jejum:
        modulo(Modulo.alimentacao);
        ref.read(abaAlimentacaoProvider.notifier).state = 2;
      case Destino.exercicios:
        modulo(Modulo.exercicios);
      case Destino.mente:
        modulo(Modulo.mente);
    }
  }

  void _voltar() => ref.read(moduloProvider.notifier).state = null;

  @override
  Widget build(BuildContext context) {
    final modulo = ref.watch(moduloProvider);
    ref.watch(sincroniaFamiliaProvider); // aparelhos da família sempre iguais
    ref.watch(conviteTreinoProvider); // convite do dia, só para quem ligou
    ref.watch(avisoDeComerProvider); // hora de comer, já com a comida
    ref.watch(avisoPodeGastarProvider); // aviso das 11h30 com o pode gastar
    return PopScope(
      canPop: modulo == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _voltar();
      },
      child: AvisoVersaoNova(
        child: switch (modulo) {
          null => EscolhaModuloScreen(onEscolher: (m) => ref.read(moduloProvider.notifier).state = m),
          Modulo.financas => const FinancasShell(),
          Modulo.alimentacao => const AlimentacaoShell(),
          Modulo.exercicios => const ExerciciosScreen(),
          Modulo.mente => const MenteScreen(),
        },
      ),
    );
  }
}

