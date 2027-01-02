import 'dart:async';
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
import '../guia/guia_tela.dart';
import '../reuniao/alarme_tela.dart';
import '../../core/reino/ficha.dart';
import '../afazeres/afazeres_tela.dart';
import '../reino/salao_tela.dart';
import '../reino/vila_tela.dart';
import '../viver/curtir_telas.dart';
import '../../core/providers/aviso_pode_gastar_provider.dart';
import '../../core/providers/cuidar_provider.dart';
import '../../core/providers/relogio_provider.dart';
import '../../core/providers/reuniao_provider.dart' show vigiaReuniaoProvider;
import '../../core/providers/afazeres_provider.dart' show vigiaVesperaProvider;
import '../afazeres/vespera_tela.dart';
import '../../core/providers/vigia_guia_provider.dart' show vigiaGuiaProvider;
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
  /// Acerta a hora de minuto em minuto e quando o app volta a abrir.
  late final AppLifecycleListener _voltou;
  late final Timer _minuto;
  void _acertarHora() {
    if (mounted) ref.read(relogioProvider.notifier).state = DateTime.now();
  }

  /// Site e celular abertos juntos: sem reler, um grava por cima do outro.
  /// Com uma refeição aberta para corrigir, a lista não pode mudar de lugar.
  void _deVolta() {
    _acertarHora();
    if (mounted && ref.read(pratoProvider)?.indice == null) ref.read(cuidarProvider.notifier).atualizar();
  }

  @override
  void initState() {
    super.initState();
    _voltou = AppLifecycleListener(onResume: _deVolta);
    _minuto = Timer.periodic(const Duration(minutes: 1), (_) => _acertarHora());
    registrarDestinos(_abrir);
    WidgetsBinding.instance.addPostFrameCallback((_) => NotificationService.abrirPeloAviso());
  }

  @override
  void dispose() {
    _voltou.dispose();
    _minuto.cancel();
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
      case Destino.reuniao:
        _voltar();
        navigatorKey.currentState?.push(MaterialPageRoute<void>(builder: (_) => const AlarmeReuniaoTela()));
      case Destino.guia:
        _voltar();
        navigatorKey.currentState?.push(MaterialPageRoute<void>(builder: (_) => const GuiaTela()));
      case Destino.vespera:
        _voltar();
        navigatorKey.currentState?.push(MaterialPageRoute<void>(builder: (_) => const VesperaTela()));
    }
  }

  void _voltar() => ref.read(moduloProvider.notifier).state = null;

  /// Cada castelo da Vila abre o seu módulo. Castelo novo = uma linha aqui.
  void _abrirCastelo(Ficha f) {
    void tela(Widget t) => navigatorKey.currentState?.push(MaterialPageRoute<void>(builder: (_) => t));
    void modulo(Modulo m) => ref.read(moduloProvider.notifier).state = m;
    switch (f.id) {
      case 'bolso':
        modulo(Modulo.financas);
      case 'alimentacao':
        modulo(Modulo.alimentacao);
      case 'exercicios':
        modulo(Modulo.exercicios);
      case 'mente':
        modulo(Modulo.mente);
      case 'lazer':
        tela(const CurtirTela());
      case 'guia':
        tela(const GuiaTela());
      case 'afazeres':
        tela(const AfazeresTela());
      case 'familia':
        tela(const SalaoTela());
    }
  }

  @override
  Widget build(BuildContext context) {
    final modulo = ref.watch(moduloProvider);
    ref.watch(sincroniaFamiliaProvider); // aparelhos da família sempre iguais
    ref.watch(conviteTreinoProvider); // convite do dia, só para quem ligou
    ref.watch(avisoDeComerProvider); // hora de comer, já com a comida
    ref.watch(avisoPodeGastarProvider); // aviso das 11h30 com o pode gastar
    ref.watch(vigiaGuiaProvider); // avisos do guia, só para quem montou
    ref.watch(vigiaVesperaProvider); // à noite, anotar o dia seguinte
    ref.watch(vigiaReuniaoProvider); // alarme de domingo e combinados do dia
    return PopScope(
      canPop: modulo == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _voltar();
      },
      child: AvisoVersaoNova(
        child: switch (modulo) {
          null => VilaTela(onAbrir: _abrirCastelo, onEscolher: (m) => ref.read(moduloProvider.notifier).state = m),
          Modulo.financas => const FinancasShell(),
          Modulo.alimentacao => const AlimentacaoShell(),
          Modulo.exercicios => const ExerciciosScreen(),
          Modulo.mente => const MenteScreen(),
        },
      ),
    );
  }
}

