/// As vitaminas e os minerais de cada prato e o que apareceu pouco na semana.
/// Conta dias em que a comida apareceu, nunca miligramas: não é diagnóstico.
library;

import 'alimentos.dart';
import 'cardapio.dart';
import 'despensa/comidas.dart' as d;
import 'nutrientes.dart';

/// Nomes gerais: "salada" não diz se foi couve ou tomate.
const _geral = {'salada', 'legumes', 'fruta', 'sopa', ''};

/// Menos dias com registro que isto, e a raposa não diz que faltou nada.
const diasParaComparar = 3;

/// Quantos dos que faltaram uma comida pode somar na escolha.
const _teto = 3;

Set<String> _de(Iterable<String> k) => {for (final e in nutrientes.entries) if (k.any(e.value.comidas.contains)) e.key};

/// O que o prato registrado traz.
Set<String> nutrientesDosItens(Itens i) => _de(i.keys.map(baseDe));

/// O que a receita traz: pelos ingredientes, quando o app sabe quais são.
Set<String> nutrientesDe(Receita r) => r.guia == null
    ? nutrientesDosItens(r.itens)
    : _de({
        for (final k in r.guia!.ing.keys) ...[k, if (!_geral.contains(d.comidas[k]?.prato ?? '')) d.comidas[k]!.prato],
      });

/// Os que apareceram em menos de dois dias da semana. [dias] traz os pratos de
/// cada dia; [fora] é o que não se deve empurrar para esta pessoa.
Set<String> poucoNaSemana(List<List<Itens>> dias, {Set<String> fora = const {}}) {
  final com = dias.where((x) => x.isNotEmpty).toList();
  if (com.length < diasParaComparar) return const {};
  final porDia = [for (final x in com) {for (final i in x) ...nutrientesDosItens(i)}];
  return {
    for (final e in nutrientes.entries)
      if (e.value.lembrar && !fora.contains(e.key) && porDia.where((x) => x.contains(e.key)).length < 2) e.key,
  };
}

double notaDosNutrientes(Set<String> pouco, Receita r) => nutrientesDe(r).intersection(pouco).length.clamp(0, _teto) * .5;

/// "vitamina C e cálcio": minúscula só no começo, para não virar "vitamina c".
String nomeNoMeio(String k) {
  final n = nutrientes[k]!.nome.split(' (').first;
  return n[0].toLowerCase() + n.substring(1);
}

/// Por que o prato ajuda; vazio quando não há o que dizer.
String fraseNutrientes(Set<String> pouco, Receita r) {
  final l = [for (final k in nutrientes.keys) if (pouco.contains(k) && nutrientesDe(r).contains(k)) nomeNoMeio(k)];
  return l.isEmpty ? '' : 'Tem ${junta(l.take(_teto).toList())}, que ${l.length == 1 ? 'apareceu' : 'apareceram'} pouco na sua semana.';
}

/// As comidas de um nutriente que esta pessoa come, pelo nome da despensa.
Map<String, String> comidasPara(String k, List<String> evita) => {
      for (final c in nutrientes[k]!.comidas)
        if (!_geral.contains(c))
          if ((d.comidas[c]?.prato.isNotEmpty == true ? d.comidas[c]!.prato : c) case final p when alimentos[p] == null || contem({p: 1}, evita).isEmpty)
            c: d.comidas[c]?.nome ?? alimentos[c]?.nome ?? c,
    };

/// Os nomes da despensa que servem para uma comida do nutriente.
bool temEmCasaDe(String c, Map<String, bool?> casa) => casa.entries.any((e) => e.value == true && (e.key == c || d.comidas[e.key]?.prato == c));
