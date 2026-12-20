import 'dart:math';
import 'package:flutter/material.dart';

/// Humores do Astrix. `celebrate` = feliz (sorri e pula), `angry` = bravo
/// (solta fumaça pelo nariz), `run` = correndo (conta para vencer).
enum AstrixMood { idle, wave, celebrate, sad, thinking, angry, run }

/// Cores tiradas da pelúcia: corpo rosa, chifre/focinheira/cascos turquesa,
/// asinha azul-clara, crina amarela, laranja, azul e rosa, olho azul.
abstract final class AstrixCores {
  static const rosa = Color(0xFFEC4A93);
  static const rosaSombra = Color(0xFFC93478);
  static const rosaLonge = Color(0xFFD63D84);
  static const rosaClaro = Color(0xFFF98CBE);
  static const turquesa = Color(0xFF3FA9AE);
  static const turquesaClaro = Color(0xFF8FD6D8);
  static const asa = Color(0xFF9BDDEB);
  static const amarelo = Color(0xFFF4C430);
  static const laranja = Color(0xFFF08A24);
  static const azul = Color(0xFF2747C9);
  static const rosaCrina = Color(0xFFFF3E8A);
  static const iris = Color(0xFF3BA0D8);
  static const tinta = Color(0xFF1A1420);
  static const palpebra = Color(0xFF3A1A2E);
  static const fumaca = Color(0xFF9AA0A6);
}

Paint preenche(Color c) => Paint()..color = c..style = PaintingStyle.fill;
Paint traco(Color c, double w) => Paint()
  ..color = c
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

/// Postura do corpo num instante da animação. `t` vai de 0 a 1 e repete.
class AstrixPose {
  AstrixPose(this.mood, this.t, this.blink) {
    final w = 2 * pi * t;
    switch (mood) {
      case AstrixMood.run:
        pulo = -sin(w * 3).abs() * 4;
        pernas = 0.75;
        passo = w * 3;
        crina = 1;
        rabo = -0.5 + sin(w * 6) * 0.15;
        asa = 0.35 + sin(w * 6) * 0.25;
        cabeca = -0.06;
      case AstrixMood.celebrate:
        pulo = -sin(w * 2).abs() * 9;
        pernas = 0.3;
        passo = w * 2;
        asa = 0.6 + sin(w * 6) * 0.5;
        rabo = sin(w * 4) * 0.4;
        cabeca = -0.05;
      case AstrixMood.angry:
        tremor = sin(w * 8) * 1.1;
        pisada = max(0, sin(w * 2)) * 0.5;
        rabo = sin(w * 8) * 0.25;
        cabeca = 0.08;
      case AstrixMood.sad:
        pulo = 2 + sin(w) * 0.6;
        rabo = 0.5;
        cabeca = 0.16;
      case AstrixMood.wave:
        pulo = sin(w) * 1.2;
        aceno = -0.9 + sin(w * 2) * 0.35;
        rabo = sin(w * 2) * 0.35;
      case AstrixMood.thinking:
        pulo = sin(w) * 0.8;
        cabeca = -0.08;
        rabo = sin(w) * 0.2;
      case AstrixMood.idle:
        pulo = sin(w) * 1.2;
        rabo = sin(w * 2) * 0.3;
        asa = 0.05 + sin(w * 2) * 0.05;
    }
  }

  final AstrixMood mood;
  final double t;
  final double blink;
  double pulo = 0, pernas = 0, passo = 0, crina = 0, rabo = 0, asa = 0;
  double cabeca = 0, tremor = 0, pisada = 0, aceno = 0;

  /// Ângulo de cada perna (0 e 2 = da frente, 1 e 3 = de trás).
  double perna(int i) {
    if (i == 0 && aceno != 0) return aceno;
    if (i == 0 && pisada > 0) return -pisada;
    const fase = [0.0, pi, 0.9, pi + 0.9];
    return pernas * sin(passo + fase[i]);
  }
}
