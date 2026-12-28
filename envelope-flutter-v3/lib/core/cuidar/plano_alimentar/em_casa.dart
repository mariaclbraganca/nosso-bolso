/// O plano encontra a despensa e o caderno: o que já tem em casa, o que falta
/// comprar e quais receitas cabem em cada refeição.
library;

import '../alimentos.dart';
import '../cardapio.dart';
import 'escolha.dart';
import 'montar.dart';
import 'respostas.dart';

/// {comida do plano: (alimentos da despensa que servem, item do prato)}.
/// O primeiro alimento é o que vai para a lista do mercado.
const _liga = <String, (List<String>, String)>{
  'arroz': (['arroz'], 'arroz'), 'batata': (['batata'], 'batata'), 'batatadoce': (['batata-doce'], 'batata'), 'mandioca': (['mandioca'], 'batata'),
  'macarrao': (['macarrao'], 'macarrao'), 'cuscuz': (['cuscuz-de-milho'], ''), 'polenta': (['polenta'], ''),
  'pao': (['pao-frances'], 'pao'), 'forma': (['pao-de-forma'], 'pao'), 'tapioca': (['tapioca'], ''), 'semgluten': (['pao-sem-gluten'], ''), 'aveia': (['aveia'], 'aveia'),
  'feijao': (['feijao'], 'feijao'), 'lentilha': (['lentilha'], 'feijao'), 'grao': (['grao-de-bico'], 'feijao'), 'ervilha': (['ervilha'], ''),
  'frango': (['frango'], 'frango'), 'bife': (['carne-bovina'], 'carne'), 'moida': (['carne-bovina'], 'carne'), 'porco': (['lombo-de-porco'], 'carne'),
  'peixe': (['peixe'], 'peixe'), 'sardinha': (['sardinha'], 'peixe'), 'ovo': (['ovos'], 'ovos'),
  'leite': (['leite'], 'leite'), 'iogurte': (['iogurte'], 'iogurte'), 'minas': (['queijo-minas'], 'queijo'), 'mussarela': (['queijo-mussarela'], 'queijo'), 'requeijao': (['requeijao'], 'queijo'),
  'banana': (['banana'], 'banana'), 'maca': (['maca'], 'maca'), 'laranja': (['laranja'], 'laranja'), 'mamao': (['mamao'], 'mamao'), 'melancia': (['melancia'], 'melancia'),
  'manga': (['manga'], 'manga'), 'abacaxi': (['abacaxi'], 'abacaxi'), 'uva': (['uva'], 'uva'), 'goiaba': (['goiaba'], 'goiaba'), 'tangerina': (['tangerina'], 'tangerina'),
  'salada': (['alface', 'tomate', 'repolho', 'couve', 'pepino', 'rucula'], 'salada'),
  'legumes': (['cenoura', 'abobrinha', 'chuchu', 'beterraba', 'brocolis', 'couve-flor', 'abobora', 'vagem'], 'legumes'),
  'azeite': (['azeite', 'oleo'], 'azeite'), 'castanha': (['castanha'], ''), 'amendoim': (['amendoim'], ''), 'abacate': (['abacate'], 'abacate'),
};

/// Nome e grupo dos que não vêm na tabela da despensa.
const _novos = {
  'cuscuz-de-milho': ('Cuscuz de milho', 'graos'), 'polenta': ('Polenta', 'graos'), 'tapioca': ('Tapioca', 'padaria'), 'pao-sem-gluten': ('Pão sem glúten', 'padaria'), 'grao-de-bico': ('Grão-de-bico', 'graos'), 'ervilha': ('Ervilha', 'graos'),
  'lombo-de-porco': ('Lombo de porco', 'carne'), 'sardinha': ('Sardinha', 'carne'), 'queijo-minas': ('Queijo minas', 'leite'), 'requeijao': ('Requeijão', 'leite'),
  'tangerina': ('Tangerina', 'fruta'), 'castanha': ('Castanha', 'novo'), 'amendoim': ('Amendoim', 'novo'),
};

enum EmCasa { tem, acabou, naoSei }

/// true tem, false acabou, null ninguém disse. Um só que tenha já serve.
EmCasa emCasa(String comida, Map<String, bool?> despensa) {
  final l = [for (final k in _liga[comida]!.$1) if (despensa.containsKey(k)) despensa[k]];
  return l.contains(true) ? EmCasa.tem : l.isNotEmpty && l.every((x) => x == false) ? EmCasa.acabou : EmCasa.naoSei;
}

/// O que pode entrar no lugar, com o que tem em casa na frente.
Map<EmCasa, List<String>> opcoesDeTroca(RespostasPlano p, LinhaPlano x, Map<String, bool?> despensa) {
  final l = p.servem(x.id, x.grupo).where(x.cabe).toList();
  return {for (final e in const [EmCasa.tem, EmCasa.naoSei, EmCasa.acabou]) if (l.any((k) => emCasa(k, despensa) == e)) e: [for (final k in l) if (emCasa(k, despensa) == e) k]};
}

/// As comidas do plano que a casa não tem certeza de ter, sem repetir.
/// A opção "OU" fica de fora: é escolha, não é obrigação.
List<String> semCerteza(PlanoDoDia dia, Map<String, bool?> despensa, EmCasa estado) => {
      for (final x in dia.linhas) if (emCasa(x.comida, despensa) == estado) _liga[x.comida]!.$1.first: x.comida,
    }.values.toList();

/// O pedido que põe estas comidas na lista do mercado, sem dizer que acabaram.
Map<String, Map<String, dynamic>> pedidoDeCompra(Iterable<String> doPlano) => {
      for (final c in doPlano)
        if (_liga[c]!.$1.first case final k) k: {'tem': null, 'levar': true, if (_novos[k] case (final nome, final grupo)) ...{'nome': nome, 'grupo': grupo}},
    };

/// O nome que vai aparecer na lista do mercado.
String chaveDaCompra(String comida) => _liga[comida]!.$1.first;

const _verdes = {'salada', 'legumes', 'sopa'};
const _momento = {'cafe': 'cafe', 'lm': 'lanche', 'almoco': 'almoco', 'lt': 'lanche', 'jantar': 'jantar', 'ceia': 'lanche'};

bool _segura(RespostasPlano p, Momento m, Receita r) {
  final alergias = [for (final x in p.varias('alerg')) if (x != 'nada') x];
  final evita = {for (final x in [...alergias, ...p.varias('evita')]) if (restricoes.containsKey(x)) x, if (p.um('mcarne') == 'nao') ...['carne', 'peixe']};
  // Ingrediente que o app não reconheceu pode ser justamente o que faz mal.
  if (alergias.isNotEmpty && (r.casa?.naoReconhecidos.isNotEmpty ?? false)) return false;
  if (!m.pode(r) || contem(r.itens, evita).isNotEmpty) return false;
  return r.itens.keys.every((k) {
    final doPlano = [for (final e in _liga.entries) if (e.value.$2 == k) e.key];
    return doPlano.isEmpty || doPlano.any(p.pode);
  });
}

/// Receitas feitas só com comidas desta refeição do plano (ou do "OU" dela).
/// As que dá para fazer com o que tem em casa vêm antes; as da família também.
List<Receita> receitasDaRefeicao(RespostasPlano p, Momento m, List<Receita> todas, String ref, List<LinhaPlano> linhas, {int quantas = 2, bool Function(String)? tem}) {
  if (p.freios.isNotEmpty || m.freio.isNotEmpty) return const [];
  final cabe = {for (final k in [for (final x in linhas) x.comida, for (final x in opcaoOu(p, ref, linhas, tem: tem)) x.$1]) _liga[k]!.$2}..remove('');
  final hora = _momento[ref]!, prato = hora == 'almoco' || hora == 'jantar';
  bool serve(Receita r) {
    final itens = {for (final k in r.itens.keys) if (k != 'azeite') k};
    if (itens.isEmpty || (prato && itens.length < 2) || !itens.every((k) => cabe.contains(k) || (prato && _verdes.contains(k)))) return false;
    if (r.casa case final c?) return c.momentos.contains(hora);
    final t = r.guia!.tipos;
    return prato ? t.contains('refeicao') || (hora == 'jantar' && t.contains('rapido') && !t.contains('lanche')) : t.contains('lanche');
  }

  final l = [for (final r in todas) if (serve(r) && _segura(p, m, r)) r];
  double nota(Receita r) => m.falta(r).length * 3.0 + m.conferir(r).length - (r.casa == null ? 0 : 1) - r.itens.length * .1;
  l.sort((a, b) => nota(a).compareTo(nota(b)));
  return l.take(quantas).toList();
}

/// Só as receitas feitas com a comida do plano, da mais parecida para a menos.
/// Sem nenhuma, melhor não sugerir do que mandar fazer outra coisa.
List<Receita> receitasQueCombinam(List<Receita> l, List<LinhaPlano> linhas) {
  final plano = itensDoPlano(linhas).keys.toSet();
  int comuns(Receita r) => r.itens.keys.where(plano.contains).length;
  final ok = [for (final r in l) if (comuns(r) >= (plano.length == 1 ? 1 : 2) && comuns(r) * 2 >= r.itens.length) r];
  int nota(Receita r) => comuns(r) * 2 - r.itens.length;
  return ok..sort((a, b) => nota(b).compareTo(nota(a)));
}

/// O que a receita usa e o plano não tem.
List<String> foraDoPlano(Receita r, List<LinhaPlano> linhas) => [
      for (final k in r.itens.keys) if (!itensDoPlano(linhas).containsKey(k)) alimentos[k]!.nome.toLowerCase(),
    ];

/// O prato do plano nas medidas do diário, para registrar com um toque.
Itens itensDoPlano(List<LinhaPlano> linhas) => {
      for (final x in linhas) if (alimentos[_liga[x.comida]!.$2] case final a?) _liga[x.comida]!.$2: a.padrao.toDouble(),
    };
