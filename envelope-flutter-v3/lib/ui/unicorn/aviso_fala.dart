import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/plano/falas.dart' show Fala;
import '../../core/services/app_navigator.dart';
import '../theme/nb_theme.dart';
import 'particle_system.dart';
import 'unicorn.dart';

/// Aviso no rodapé dito por um unicórnio, com Desfazer.
void avisarComo(Fala f, {VoidCallback? desfazer}) {
  scaffoldMessengerKey.currentState
    ?..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Row(children: [
        UnicornWidget(type: f.quem, mood: f.humor, size: 44, animate: false),
        const SizedBox(width: NBSpacing.s),
        Expanded(child: Text(f.texto)),
      ]),
      duration: const Duration(seconds: 6),
      persist: false,
      action: desfazer == null ? null : SnackBarAction(label: 'Desfazer', textColor: NBColors.ambar, onPressed: desfazer),
    ));
}

/// Confete por cima de tudo, por pouco tempo (não prende o toque).
void festejar() {
  final overlay = navigatorKey.currentState?.overlay;
  if (overlay == null || MediaQuery.disableAnimationsOf(overlay.context)) return;
  final confete = OverlayEntry(
    builder: (_) => const Positioned.fill(child: ExcludeSemantics(child: FullScreenParticles(type: ParticleType.teamBurst))),
  );
  overlay.insert(confete);
  Timer(const Duration(milliseconds: 2600), confete.remove);
}
