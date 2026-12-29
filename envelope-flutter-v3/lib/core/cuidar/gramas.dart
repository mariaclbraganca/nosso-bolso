/// Tudo em gramas: a balança diz o número e o app guarda esse número.
/// A medida caseira fica como ajuda, para quem está sem balança.
library;

import 'alimentos.dart';

/// O maior peso de uma comida num prato só.
const gramasMaximo = 2000;

int gramas(String k, double v) => (v * alimentos[k]!.peso).round();
double deGramas(String k, num g) => g.clamp(1, gramasMaximo) / alimentos[k]!.peso;

/// Quanto cada toque em mais ou menos muda.
int passoEmGramas(String k) => k == 'ovos' ? 50 : alimentos[k]!.peso <= 5 ? 1 : alimentos[k]!.peso <= 25 ? 5 : 10;

/// Um toque cai sempre num número redondo: 137 vira 140 ou 130.
double tocarGramas(String k, double v, {required bool mais}) {
  final g = gramas(k, v), p = passoEmGramas(k), novo = mais ? (g ~/ p + 1) * p : ((g - 1) ~/ p) * p;
  return novo <= 0 ? 0 : deGramas(k, novo);
}

/// "150 g"
String medida(String k, double v) => '${gramas(k, v)} g';

/// "4 colheres", "meia concha", "1 pote e meio"... Vazia quando é pouco demais para medir assim.
String medidaCaseira(String k, double exato) {
  final v = (exato * 2).round() / 2;
  if (v == 0) return '';
  final a = alimentos[k]!;
  if (a is AlimentoProprio) return '';
  final nome = v > 1 ? a.varias : a.uma;
  final meio = RegExp(r'^(pires|pegador|fil|bife|pote|copo|peda|fio)').hasMatch(a.uma) ? 'meio' : 'meia';
  final inteiro = v.floor(), quebra = v > inteiro;
  if (inteiro == 0) return '$meio $nome';
  return '$inteiro ${inteiro == 1 && quebra ? a.uma : nome}${quebra ? ' e $meio' : ''}';
}

/// "150 g" ou "1,5 kg" escritos pela pessoa; mililitro conta como grama.
double? gramasNoTexto(String limpo) {
  final m = RegExp(r'(\d+(?:[.,]\d+)?)\s*(kg|quilos?|g|gramas?|ml|l|litros?)\b').firstMatch(limpo);
  if (m == null) return null;
  final n = double.parse(m[1]!.replaceAll(',', '.')), u = m[2]!;
  final g = n * (u == 'kg' || u.startsWith('quilo') || u == 'l' || u.startsWith('litro') ? 1000 : 1);
  return g > 0 ? g : null;
}

/// Lê o que foi guardado, ignorando o que o app não conhece. Os gramas valem
/// mais; refeição antiga só tem a medida caseira.
/// [proprios] descreve as comidas fora da tabela, que o app passa a conhecer.
Itens itensDe(Object? medidas, [Object? pesos, Object? proprios]) {
  for (final x in proprios is Map ? proprios.values : const []) {
    AlimentoProprio.ler(x)?.registrar();
  }
  Iterable<MapEntry<String, double>> bons(Object? m) =>
      [for (final e in ((m as Map?) ?? const {}).entries) if (alimentos.containsKey(e.key) && e.value is num && (e.value as num) > 0) MapEntry('${e.key}', (e.value as num).toDouble())];
  return {for (final e in bons(medidas)) e.key: e.value, for (final e in bons(pesos)) e.key: deGramas(e.key, e.value)};
}

/// Como a refeição é guardada: "g" são os gramas; "i" é a medida caseira
/// arredondada, para o celular que ainda não atualizou.
Map<String, dynamic> guardarItens(Itens itens) => {
      'i': {for (final e in itens.entries) e.key: ((e.value * 2).round() / 2).clamp(.5, 12)},
      'g': {for (final e in itens.entries) e.key: gramas(e.key, e.value)},
      if (itens.keys.any((k) => alimentos[k] is AlimentoProprio)) 'x': {for (final k in itens.keys) if (alimentos[k] case final AlimentoProprio a) k: a.json},
    };
