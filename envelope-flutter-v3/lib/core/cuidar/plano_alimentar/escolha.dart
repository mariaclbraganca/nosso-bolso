/// Qual comida entra em cada linha do plano e a opção "OU" de cada refeição.
library;

import 'dart:math';
import 'montar.dart';
import 'respostas.dart';
import 'trocas.dart';

const _combina = {
  'cafe': {GrupoTroca.carne: ['ovo'], GrupoTroca.leite: ['leite', 'minas'], GrupoTroca.fruta: ['banana', 'mamao']},
  'lm': {GrupoTroca.fruta: ['maca', 'tangerina'], GrupoTroca.gordura: ['castanha', 'abacate']},
  'almoco': {GrupoTroca.carne: ['frango', 'bife']},
  'lt': {GrupoTroca.pao: ['tapioca', 'pao'], GrupoTroca.leite: ['iogurte', 'minas'], GrupoTroca.fruta: ['mamao', 'laranja'], GrupoTroca.carne: ['ovo']},
  'jantar': {GrupoTroca.carne: ['moida', 'peixe', 'ovo'], GrupoTroca.verde: ['legumes']},
  'ceia': {GrupoTroca.fruta: ['maca', 'uva']},
};
const _amadas = {'arroz': 'arroz', 'feijao': 'feijao', 'pao': 'pao', 'carne': 'bife', 'frango': 'frango', 'queijo': 'minas', 'fruta': 'banana', 'salada': 'salada'};

/// Gosto primeiro no prato principal; nos lanches, o que combina com a hora.
String? escolheComida(RespostasPlano p, GrupoTroca g, String ref) {
  final l = p.podem(g), lanche = ref == 'cafe' || ref == 'lt';
  if (g == GrupoTroca.carne && lanche) return l.contains('ovo') ? 'ovo' : null;
  final repete = p.um('repete') == 'repete' && ref == 'jantar' && g == GrupoTroca.carne;
  final pref = repete ? const ['frango', 'bife'] : _combina[ref]?[g] ?? const <String>[];
  final gosta = [for (final x in p.varias('ama')) if (_amadas[x] case final k? when trocas[k]!.grupo == g) k];
  final gostoAntes = ref == 'almoco' || g == GrupoTroca.pao || (g == GrupoTroca.leite && ref != 'cafe') || repete;
  return (gostoAntes ? [...gosta, ...pref] : [...pref, ...gosta]).where(l.contains).firstOrNull ?? l.firstOrNull;
}

typedef Parte = (String comida, int porcoes);

/// Outra comida pronta que vale mais ou menos o mesmo; vazio quando não há.
/// Vem antes a que usa mais coisas que já estão em casa.
List<Parte> opcaoOu(RespostasPlano p, String ref, List<LinhaPlano> linhas, {bool Function(String)? tem}) {
  String? melhor(Iterable<String> l) => (tem == null ? null : l.where(tem).firstOrNull) ?? l.firstOrNull;
  final alvo = linhas.fold(0.0, (t, x) => t + x.kcal);
  final pao = melhor(const ['pao', 'tapioca', 'forma', 'semgluten'].where(p.pode)), verde = melhor(p.podem(GrupoTroca.verde));
  final usada = linhas.where((x) => x.grupo == GrupoTroca.fruta).firstOrNull?.comida;
  final fruta = melhor(p.podem(GrupoTroca.fruta).where((x) => x != usada));
  final opcoes = <List<(String?, int)>>[
    ...switch (ref) {
      'cafe' => [[('aveia', 2), ('iogurte', 1), (fruta, 1)], [('tapioca', 2), ('minas', 1), (fruta, 1)], [('cuscuz', 2), ('ovo', 2), (fruta, 1)]],
      'almoco' => [
          [('macarrao', 3), ('moida', 2), ('feijao', 1), (verde, 1), ('azeite', 1)],
          [('arroz', 3), ('ovo', 2), ('feijao', 2), (verde, 1), ('azeite', 1)],
          [('arroz', 3), ('grao', 4), (verde, 1), ('azeite', 1)],
        ],
      'lt' => [[('cuscuz', 1), ('ovo', 1), (fruta, 1)], [('forma', 2), ('minas', 1), (fruta, 1)], [('tapioca', 1), ('castanha', 2), (fruta, 1)]],
      'jantar' => [
          [(pao, 2), ('ovo', 2), (verde, 1), ('azeite', 1)],
          [(pao, 2), ('ovo', 3), ('minas', 1), (verde, 1), ('azeite', 1)],
          [(pao, 2), ('frango', 2), (verde, 1), ('azeite', 1)],
          [(pao, 2), ('grao', 4), (verde, 1)],
        ],
      'lm' => [[('iogurte', 1)], [('iogurte', 1), (fruta, 1)], [('castanha', 1)], [(fruta, 1), ('amendoim', 2)]],
      _ => [[('leite', 1)], [('leite', 1), ('aveia', 1)], [(fruta, 1)]],
    },
  ];
  double soma(List<Parte> l) => l.fold(0.0, (t, x) => t + trocas[x.$1]!.grupo.kcal * x.$2);
  var boa = const <Parte>[];
  var falta = 99;
  final minimo = ref == 'lm' || ref == 'ceia' ? 1 : 2;
  for (final o in opcoes) {
    final l = <Parte>[for (final (k, n) in o) if (k != null && p.pode(k)) (k, n)];
    if (l.length < minimo) continue;
    final i = l.indexWhere((x) => const [GrupoTroca.arroz, GrupoTroca.pao].contains(trocas[x.$1]!.grupo));
    if (i >= 0) {
      final (k, n) = l[i];
      final kcal = trocas[k]!.grupo.kcal;
      l[i] = (k, (n + ((alvo - soma(l)) / kcal).round()).clamp(1, k == 'aveia' ? 3 : ref == 'almoco' ? 7 : k == 'tapioca' ? 3 : 5));
    }
    if (ref == 'jantar' && fruta != null && alvo - soma(l) > 60) l.add((fruta, 1));
    if ((soma(l) - alvo).abs() <= max(90, alvo * .2)) {
      if (tem == null) return l;
      final f = l.where((x) => !tem(x.$1)).length;
      if (f < falta) (boa, falta) = (l, f);
    }
  }
  return boa;
}
