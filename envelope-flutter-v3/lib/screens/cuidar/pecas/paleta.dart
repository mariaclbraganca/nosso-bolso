import 'package:flutter/material.dart';
import '../../../ui/theme/nb_theme.dart';

/// As cores que as peças usam. Sem nenhuma [Paleta] em volta, são as do app.
class Cores {
  const Cores(this.forte, this.funda, this.clara, this.linha, this.fundo);
  final Color forte, funda, clara, linha, fundo;

  /// Fundo de botão que ainda não pode ser tocado.
  Color get parado => this == app ? NBColors.afundado : clara;
  static const app = Cores(NBColors.verde, NBColors.verdeProfundo, NBColors.verdeClaro, NBColors.linha, Color(0xFFF1F2F7));
}

/// Troca as cores de tudo o que está dentro dela, sem mexer no resto do app.
class Paleta extends InheritedWidget {
  Paleta(this.cores, {super.key, required Widget child}) : super(child: Builder(builder: (c) => _tema(c, cores, child)));
  final Cores cores;

  static Cores de(BuildContext c) => c.dependOnInheritedWidgetOfExactType<Paleta>()?.cores ?? Cores.app;

  static Widget _tema(BuildContext context, Cores c, Widget child) {
    final t = Theme.of(context);
    OutlineInputBorder borda(Color cor, double w) => OutlineInputBorder(borderRadius: const BorderRadius.all(Radius.circular(NBRadius.campo)), borderSide: BorderSide(color: cor, width: w));
    return Theme(
      data: t.copyWith(
        colorScheme: t.colorScheme.copyWith(primary: c.forte, outline: c.linha),
        textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(foregroundColor: c.forte).merge(t.textButtonTheme.style?.copyWith(foregroundColor: WidgetStatePropertyAll(c.forte)))),
        inputDecorationTheme: t.inputDecorationTheme.copyWith(enabledBorder: borda(c.linha, 1.5), focusedBorder: borda(c.forte, 2)),
        progressIndicatorTheme: ProgressIndicatorThemeData(color: c.forte),
      ),
      child: child,
    );
  }

  @override
  bool updateShouldNotify(Paleta antiga) => antiga.cores != cores;
}
