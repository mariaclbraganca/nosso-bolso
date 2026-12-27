part of 'nb_theme.dart';

ThemeData nossoBolsoTheme() {
  final base = ThemeData(useMaterial3: true, brightness: Brightness.light);
  return base.copyWith(
    scaffoldBackgroundColor: NBColors.papel,
    colorScheme: const ColorScheme.light(
      primary: NBColors.verde,
      onPrimary: Colors.white,
      secondary: NBColors.ambar,
      onSecondary: NBColors.tinta,
      surface: NBColors.cartao,
      onSurface: NBColors.tinta,
      error: NBColors.estouro,
      outline: NBColors.linha,
    ),
    textTheme: GoogleFonts.figtreeTextTheme(base.textTheme).apply(
      bodyColor: NBColors.tinta,
      displayColor: NBColors.tinta,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: NBColors.papel,
      foregroundColor: NBColors.tinta,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: NBText.secao,
    ),
    dividerTheme: const DividerThemeData(color: NBColors.linha, thickness: 1, space: 1),
    cardTheme: const CardThemeData(
      color: NBColors.cartao,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(NBRadius.cartao)),
        side: BorderSide(color: NBColors.linha),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: NBColors.verde,
        foregroundColor: Colors.white,
        disabledBackgroundColor: NBColors.afundado,
        disabledForegroundColor: NBColors.tintaSuave,
        minimumSize: const Size(64, 54),
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(NBRadius.cartao))),
        textStyle: GoogleFonts.figtree(fontSize: 16, fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: NBColors.tinta,
        minimumSize: const Size(64, 54),
        side: const BorderSide(color: NBColors.tinta, width: 1.5),
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(NBRadius.cartao))),
        textStyle: GoogleFonts.figtree(fontSize: 16, fontWeight: FontWeight.w700),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: NBColors.verde,
        textStyle: GoogleFonts.figtree(fontSize: 14, fontWeight: FontWeight.w700),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: NBColors.cartao,
      hintStyle: NBText.corpo.copyWith(color: NBColors.tintaSuave),
      labelStyle: NBText.rotulo.copyWith(color: NBColors.tintaSuave),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
      enabledBorder: const OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(NBRadius.campo)),
        borderSide: BorderSide(color: NBColors.linha, width: 1.5),
      ),
      focusedBorder: const OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(NBRadius.campo)),
        borderSide: BorderSide(color: NBColors.tinta, width: 1.5),
      ),
      errorBorder: const OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(NBRadius.campo)),
        borderSide: BorderSide(color: NBColors.estouro, width: 1.5),
      ),
      focusedErrorBorder: const OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(NBRadius.campo)),
        borderSide: BorderSide(color: NBColors.estouro, width: 1.5),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: NBColors.tinta,
      contentTextStyle: NBText.corpo.copyWith(color: NBColors.papel),
      behavior: SnackBarBehavior.floating,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(NBRadius.campo))),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: NBColors.cartao,
      modalBarrierColor: Color(0x8C1A2420),
      showDragHandle: true,
      dragHandleColor: NBColors.linha,
      dragHandleSize: Size(40, 5),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(NBRadius.sheet)),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: NBColors.cartao,
      indicatorColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      height: 64,
      iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(
            color: s.contains(WidgetState.selected) ? NBColors.verde : NBColors.tintaSuave,
            size: 22,
          )),
      labelTextStyle: WidgetStateProperty.resolveWith((s) => GoogleFonts.figtree(
            fontSize: 11,
            fontWeight: s.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w600,
            color: s.contains(WidgetState.selected) ? NBColors.verde : NBColors.tintaSuave,
          )),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: NBColors.tinta,
      foregroundColor: NBColors.papel,
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(20))),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: NBColors.verde),
  );
}
