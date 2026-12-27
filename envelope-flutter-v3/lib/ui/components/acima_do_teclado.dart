import 'package:flutter/material.dart';

/// Sobe a janela para cima do teclado. Precisa ler o contexto da própria
/// janela: o da tela de trás não sabe que o teclado abriu.
class AcimaDoTeclado extends StatelessWidget {
  const AcimaDoTeclado({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      Padding(padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom), child: child);
}
