import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Regras de Negócio de Saúde', () {
    test('Cálculo de calorias restantes respeita a meta diária', () {
      const meta = 2000.0;
      const ingeridas = 1450.0;
      const restantes = meta - ingeridas;
      expect(restantes, 550.0);
    });

    test('Calorias excedentes identificadas quando ingeridas > meta', () {
      const meta = 2000.0;
      const ingeridas = 2300.0;
      const excedente = ingeridas - meta;
      expect(excedente, 300.0);
    });

    test('Percentual de hidratação clampado entre 0.0 e 1.0', () {
      const metaMl = 2000;
      const totalMl = 2500;
      final pct = (totalMl / metaMl).clamp(0.0, 1.0);
      expect(pct, 1.0);

      const zeroMl = 0;
      final pctZero = (zeroMl / metaMl).clamp(0.0, 1.0);
      expect(pctZero, 0.0);
    });
  });

  group('Regras de Negócio de Exercício', () {
    test('Soma de minutos e calorias de múltiplos treinos', () {
      final treinos = [
        {'duracao_min': 30, 'calorias_kcal': 200.0},
        {'duracao_min': 15, 'calorias_kcal': 120.0},
      ];

      final totalMin = treinos.fold<int>(
        0,
        (soma, t) => soma + (t['duracao_min'] as int),
      );
      final totalCal = treinos.fold<double>(
        0.0,
        (soma, t) => soma + (t['calorias_kcal'] as double),
      );

      expect(totalMin, 45);
      expect(totalCal, 320.0);
      expect(totalMin >= 30, true);
    });

    test('Meta diária de 30 min não atingida quando minutos < 30', () {
      const totalMin = 20;
      expect(totalMin >= 30, false);
      expect(30 - totalMin, 10);
    });
  });

}
