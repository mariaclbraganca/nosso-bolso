import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/services/app_navigator.dart';
import '../theme/nb_theme.dart';

OverlayEntry? _atual;
Timer? _timer;

/// Aviso no topo da tela, por cima de tudo (inclusive dos formulários que
/// sobem de baixo). O SnackBar fica atrás do formulário aberto e o erro some.
/// Devolve false se não há tela montada (aí quem chamou usa o SnackBar).
bool avisarNoTopo(String texto, {required Color cor}) {
  final overlay = navigatorKey.currentState?.overlay;
  if (overlay == null) return false;
  _timer?.cancel();
  _atual?.remove();
  final entrada = OverlayEntry(
    builder: (context) => Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Material(
            color: cor,
            elevation: 6,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: _fechar,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: Text(texto, style: NBText.corpo.copyWith(color: Colors.white)),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  _atual = entrada;
  overlay.insert(entrada);
  _timer = Timer(const Duration(seconds: 4), _fechar);
  return true;
}

void _fechar() {
  _timer?.cancel();
  _atual?.remove();
  _atual = null;
}
