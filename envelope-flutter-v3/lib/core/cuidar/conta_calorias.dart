/// Um número por refeição e por dia, com a margem do que se sabe: comida pesada
/// varia pouco; tamanho no olho varia mais. As margens são escolha nossa.
library;

import 'dart:math';
import 'alimentos.dart';

/// Juntam comidas muito diferentes: nem a balança dá certeza.
const _largas = {'doce', 'pizza', 'suco'};

double _margem(String k, bool pesado) {
  final a = alimentos[k]!;
  if (!pesado || _largas.contains(k)) return .3;
  return a is AlimentoProprio && a.estimada ? .2 : .1;
}

class ContaCalorias {
  const ContaCalorias(this.kcal, this.erro, {this.falta = false});

  /// Os itens de um prato; [pesados] são os que têm o peso certo.
  factory ContaCalorias.doPrato(Itens i, Set<String> pesados) => ContaCalorias.somar([
        for (final e in i.entries)
          if (alimentos[e.key]!.energia * e.value case final double k)
            ContaCalorias(k, k * _margem(e.key, pesados.contains(e.key)), falta: semCalorias(e.key)),
      ]);

  /// Um erro para mais compensa outro para menos, por isso a margem não se soma.
  factory ContaCalorias.somar(Iterable<ContaCalorias> l) => ContaCalorias(
        l.fold(0.0, (t, x) => t + x.kcal), sqrt(l.fold(0.0, (t, x) => t + x.erro * x.erro)), falta: l.any((x) => x.falta));

  final double kcal, erro;

  /// Tem comida que o app não conhece e ficou fora da conta.
  final bool falta;

  static int _dez(double x) => (x / 10).round() * 10;
  int get valor => _dez(kcal);
  String get texto => kcal <= 0 ? (falta ? 'Sem calorias' : 'Quase sem calorias') : 'Cerca de $valor calorias${falta ? ', sem contar o que não conheço' : ''}';
  String get varia => 'Pode variar de ${_dez(kcal - erro)} a ${_dez(kcal + erro)}';
}

bool semCalorias(String k) => switch (alimentos[k]) { AlimentoProprio(kcal: null) => true, _ => false };
