import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

part 'nb_theme_material.dart';


class NBColors {
  static const papel = Color(0xFFE3F0FA); // azul bebê (fundo do app)
  static const cartao = Color(0xFFFFFFFF);
  static const afundado = Color(0xFFD4E6F4);
  static const linha = Color(0xFFC9DCEC);
  static const tinta = Color(0xFF1A2420);
  static const tintaSuave = Color(0xFF5A635E);

  static const verde = Color(0xFF0E6B57);
  static const verdeProfundo = Color(0xFF0A4F40);
  static const verdeClaro = Color(0xFFD5E8DF);

  static const reserva = Color(0xFF2D5B87);
  static const reservaClaro = Color(0xFFDCE6F0);

  static const ambar = Color(0xFFF2B544);
  static const ambarTexto = Color(0xFF8A5208);
  static const ambarClaro = Color(0xFFF8E6C2);
  static const ambarBarra = Color(0xFFD98E1C);

  static const estouro = Color(0xFFB23A2A);
  static const estouroClaro = Color(0xFFF5DAD3);

  static const lavanda = Color(0xFF6B5B95);
  static const lavandaClara = Color(0xFFE6E1F0);
}

enum NaturezaEnvelope {
  consumo,
  reserva,
  objetivo;

  static NaturezaEnvelope from(Map<String, dynamic> env) {
    final n = env['natureza'] as String?;
    if (n == 'objetivo') return NaturezaEnvelope.objetivo;
    if (n == 'reserva' || env['is_reserva'] == true) return NaturezaEnvelope.reserva;
    return NaturezaEnvelope.consumo;
  }

  String get rotulo => switch (this) {
        NaturezaEnvelope.consumo => 'Consumo',
        NaturezaEnvelope.reserva => 'Reserva',
        NaturezaEnvelope.objetivo => 'Objetivo',
      };

  Color get aba => switch (this) {
        NaturezaEnvelope.consumo => NBColors.verdeClaro,
        NaturezaEnvelope.reserva => NBColors.reservaClaro,
        NaturezaEnvelope.objetivo => NBColors.ambarClaro,
      };

  Color get forte => switch (this) {
        NaturezaEnvelope.consumo => NBColors.verde,
        NaturezaEnvelope.reserva => NBColors.reserva,
        NaturezaEnvelope.objetivo => NBColors.ambarTexto,
      };
}

class NBSpacing {
  static const xs = 4.0, s = 8.0, m = 12.0, l = 16.0, xl = 20.0, xxl = 24.0, x3 = 32.0, x4 = 48.0;
  static const margemTela = 16.0;
  static const alvoToque = 48.0;
}

class NBRadius {
  static const chip = 8.0;
  static const campo = 12.0;
  static const cartao = 14.0;
  static const destaque = 20.0;
  static const sheet = 24.0;
  static const pilula = 999.0;
}

class NBText {
  static const _tab = [FontFeature.tabularFigures()];

  static TextStyle saldo = GoogleFonts.bricolageGrotesque(
      fontSize: 44, height: 48 / 44, fontWeight: FontWeight.w800, letterSpacing: -0.88, fontFeatures: _tab, color: NBColors.tinta);
  static TextStyle tituloTela = GoogleFonts.bricolageGrotesque(
      fontSize: 28, height: 32 / 28, fontWeight: FontWeight.w700, color: NBColors.tinta);
  static TextStyle valorCartao = GoogleFonts.bricolageGrotesque(
      fontSize: 22, fontWeight: FontWeight.w700, fontFeatures: _tab, color: NBColors.tinta);
  static TextStyle secao = GoogleFonts.bricolageGrotesque(
      fontSize: 18, height: 24 / 18, fontWeight: FontWeight.w700, color: NBColors.tinta);
  static TextStyle corpo = GoogleFonts.figtree(
      fontSize: 15, height: 22 / 15, fontWeight: FontWeight.w500, fontFeatures: _tab, color: NBColors.tinta);
  static TextStyle rotulo = GoogleFonts.figtree(
      fontSize: 13, height: 18 / 13, fontWeight: FontWeight.w700, color: NBColors.tinta);
  static TextStyle legenda = GoogleFonts.figtree(
      fontSize: 12, height: 16 / 12, fontWeight: FontWeight.w500, color: NBColors.tintaSuave);
  static TextStyle eyebrow = GoogleFonts.figtree(
      fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.9, color: NBColors.tintaSuave);
}

final _brl = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$', decimalDigits: 2);
final _brlCurto = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$', decimalDigits: 0);

/// "R$ 1.240,00" · negativos com sinal de menos tipográfico: "−R$ 42,00".
String brl(num valor, {bool sinal = false, bool curto = false}) {
  final f = curto ? _brlCurto : _brl;
  final abs = f.format(valor.abs());
  if (valor < 0) return '−$abs';
  if (sinal && valor > 0) return '+$abs';
  return abs;
}
