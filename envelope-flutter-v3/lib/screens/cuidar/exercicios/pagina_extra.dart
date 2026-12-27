import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/cuidar_provider.dart';
import '../../../core/providers/extra_provider.dart';
import '../../../core/services/cuidar_api_service.dart';
import '../../../core/services/paginas_celular.dart';
import '../../../ui/theme/nb_theme.dart';
import '../pecas/tela_simples.dart';
import 'pecas_treino.dart' show BarraProgresso;

/// O botão da página liberada; sem página, não ocupa nem espaço.
class BotaoExtra extends ConsumerWidget {
  const BotaoExtra({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(extraProvider).valueOrNull;
    return p == null ? const SizedBox.shrink() : BotaoGrande(p.titulo, p.sub, icone: 'passo', onTap: () => abrirTela(context, PaginaExtraTela(p)));
  }
}

class PaginaExtraTela extends ConsumerStatefulWidget {
  const PaginaExtraTela(this.pagina, {super.key});
  final PaginaExtra pagina;

  @override
  ConsumerState<PaginaExtraTela> createState() => _PaginaExtraTelaState();
}

class _PaginaExtraTelaState extends ConsumerState<PaginaExtraTela> with WidgetsBindingObserver {
  var _prontos = 0, _total = 1, _erro = false;
  String? _pasta;
  MethodChannel? _canal;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _preparar();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _canal?.setMethodCallHandler(null);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.paused) _canal?.invokeMethod('parar');
    if (s == AppLifecycleState.resumed) _canal?.invokeMethod('seguir');
  }

  Future<void> _preparar() async {
    final celular = ref.read(paginasCelularProvider), api = ref.read(cuidarApiProvider);
    try {
      await prepararPagina(api, celular, widget.pagina, (p, t) {
        if (!mounted) return;
        setState(() {
          _prontos = p;
          _total = t;
        });
      });
      final pasta = await celular.pasta(widget.pagina.dono);
      if (mounted) setState(() => _pasta = pasta);
    } catch (e) {
      debugPrint('[Extra] $e');
      if (mounted) setState(() => _erro = true);
    }
  }

  /// A página decide se volta uma tela ou sai; se ela não abriu, sai daqui.
  Future<void> _voltar() async {
    final soube = await _canal?.invokeMethod<bool>('voltar') ?? false;
    if (!soube && mounted) Navigator.of(context).pop();
  }

  void _ligar(int id) => _canal = MethodChannel('com.nossabolso/pagina_$id')
    ..setMethodCallHandler((c) async {
      if (!mounted) return;
      switch (c.method) {
        case 'guardar':
          await ref.read(cuidarProvider.notifier).guardarSecao('extra', {'dados': c.arguments as String});
        case 'avisos':
          lembrarPausas((jsonDecode(c.arguments as String) as List).cast<int>(), widget.pagina.titulo);
        case 'sair':
          Navigator.of(context).pop();
      }
    });

  @override
  Widget build(BuildContext context) {
    final cuidar = ref.watch(cuidarProvider);
    if (_erro) {
      return TelaSimples(widget.pagina.titulo, filhos: [
        Text('Não consegui baixar os vídeos agora. Confira a internet e tente de novo. O que já chegou fica guardado.', style: NBText.corpo),
        BotaoLargo('Tentar de novo', tipo: TipoBotao.principal, onTap: () {
          setState(() => _erro = false);
          _preparar();
        }),
      ]);
    }
    if (_pasta == null || !cuidar.hasValue) {
      return TelaSimples(widget.pagina.titulo, filhos: [
        Text('Preparando os vídeos e a voz', style: grande),
        const SizedBox(height: 6),
        Semantics(liveRegion: true, child: Text('$_prontos de $_total. Só na primeira vez. Depois abre sem internet.', style: NBText.corpo)),
        const SizedBox(height: 14),
        BarraProgresso(_total == 0 ? 1 : _prontos / _total, NBColors.verde),
      ]);
    }
    final android = !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
    return PopScope(
      canPop: _canal == null,
      onPopInvokedWithResult: (saiu, _) => saiu ? null : _voltar(),
      child: Scaffold(
        backgroundColor: const Color(0xFFF1F2F7),
        body: SafeArea(
          child: !android
              ? const SizedBox.expand()
              : AndroidView(
                  viewType: 'com.nossabolso/pagina',
                  creationParams: {'pasta': _pasta, 'dados': '${cuidar.value!.secao('extra')['dados'] ?? ''}'},
                  creationParamsCodec: const StandardMessageCodec(),
                  onPlatformViewCreated: (id) => setState(() => _ligar(id)),
                ),
        ),
      ),
    );
  }
}
