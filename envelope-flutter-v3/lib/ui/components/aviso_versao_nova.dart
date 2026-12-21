import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/services/versao_app_service.dart';
import '../theme/nb_theme.dart';

/// Faixa no topo do app quando há um APK mais novo publicado. Tocar baixa o
/// APK; o Android abre a tela de instalação (sempre pede a confirmação).
class AvisoVersaoNova extends StatefulWidget {
  const AvisoVersaoNova({super.key, required this.child});
  final Widget child;

  @override
  State<AvisoVersaoNova> createState() => _AvisoVersaoNovaState();
}

class _AvisoVersaoNovaState extends State<AvisoVersaoNova> with WidgetsBindingObserver {
  VersaoNova? _nova;
  bool _fechado = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _conferir();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Confere de novo quando o app volta para a frente (fica aberto por dias).
  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) _conferir();
  }

  Future<void> _conferir() async {
    final n = await conferirVersaoNova();
    if (!mounted || n?.versao == _nova?.versao) return;
    setState(() {
      _nova = n;
      _fechado = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final n = _nova;
    if (n == null || _fechado) return widget.child;
    return Column(
      children: [
        Material(
          color: NBColors.verde,
          child: SafeArea(
            bottom: false,
            child: InkWell(
              onTap: () => launchUrl(Uri.parse(n.url), mode: LaunchMode.externalApplication),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 4, 10),
                child: Row(children: [
                  const Icon(Icons.system_update_rounded, color: Colors.white),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Saiu uma versão nova do app (${n.versao})',
                          style: NBText.rotulo.copyWith(color: Colors.white)),
                      Text(n.novidades?.isNotEmpty == true ? n.novidades! : 'Toque aqui para instalar.',
                          style: NBText.legenda.copyWith(color: Colors.white), maxLines: 2, overflow: TextOverflow.ellipsis),
                    ]),
                  ),
                  IconButton(
                    tooltip: 'Agora não',
                    icon: const Icon(Icons.close_rounded, color: Colors.white),
                    onPressed: () => setState(() => _fechado = true),
                  ),
                ]),
              ),
            ),
          ),
        ),
        Expanded(child: MediaQuery.removePadding(context: context, removeTop: true, child: widget.child)),
      ],
    );
  }
}
