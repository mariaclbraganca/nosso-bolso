/// Receitas ensinadas passo a passo, com a quantidade de cada ingrediente
/// para 1 pessoa. São exemplos do app: comida de casa, simples e barata.
library;

import '../cardapio.dart';
import 'comidas.dart';

/// A parte da receita que ensina: tipos, ingredientes e passos.
class Guia {
  const Guia(this.tipos, this.ing, this.passos, this.figura);
  final Set<String> tipos;

  /// {chave do alimento: (quantidade para 1 pessoa, medida)}
  final Map<String, (double, String)> ing;

  /// O que fazer e o que usar em cada passo.
  final List<(String, List<String>)> passos;
  final String figura;
}

// nome | tipos | minutos | figura | no prato | ingredientes, e depois um passo por linha: texto | o que usa
const _livro = '''
# Frango grelhado com arroz e salada|refeicao leve|25|frango|frango 1, arroz 4, salada 1, azeite 1|Frango 1 fil, Arroz 4 col, Alface 3 fol, Tomate .5 un, Limão .5 un, Óleo 1 cha, Sal 1 pit
Esta receita usa arroz já cozido. Se não tiver, comece por ele: leva uns 20 minutos.|Arroz
Esprema o limão no frango e ponha o sal. Espere 5 minutos.|Frango,Limão,Sal
Aqueça o óleo na frigideira. Grelhe o frango por uns 5 minutos de cada lado. Corte no meio: não pode ter parte rosada.|Óleo,Frango
Lave a alface e o tomate. Corte o tomate.|Alface,Tomate
Aqueça o arroz e monte o prato.|Arroz
# Carne de panela com batata e cenoura|refeicao|50|panela|carne 1, batata 3, legumes 2, azeite 1|Carne bovina 120 g, Batata 1 un, Cenoura .5 un, Cebola .25 un, Alho 1 den, Óleo 1 cha, Sal 1 pit
Corte a carne em cubos. Descasque e corte a batata e a cenoura em pedaços grandes. Pique a cebola e o alho.|Carne bovina,Batata,Cenoura,Cebola,Alho
Aqueça o óleo na panela de pressão, em fogo médio. Ponha a carne e mexa até ficar marrom por fora.|Óleo,Carne bovina
Junte a cebola, o alho e o sal. Mexa por 2 minutos.|Cebola,Alho,Sal
Ponha água até cobrir a carne. Feche a panela. Quando começar a chiar, conte 25 minutos em fogo baixo.|
Desligue o fogo. Espere toda a pressão sair. Só depois abra a panela.|
Ponha a batata e a cenoura. Cozinhe com a panela aberta por 12 minutos. Está pronto quando o garfo entrar fácil.|Batata,Cenoura
# Macarrão com molho e carne|refeicao|25|massa|macarrao 1, carne .5, azeite 1|Macarrão 80 g, Carne bovina 80 g, Molho de tomate 4 col, Cebola .25 un, Óleo 1 cha, Sal 1 pit
Ponha água para ferver numa panela grande, com o sal.|Sal
Pique a carne e a cebola bem miúdas.|Carne bovina,Cebola
Quando a água ferver, ponha o macarrão. Conte o tempo que está escrito no pacote.|Macarrão
Em outra panela, aqueça o óleo. Ponha a carne e a cebola. Mexa até a carne ficar toda marrom.|Óleo,Carne bovina,Cebola
Junte o molho de tomate. Deixe ferver por 5 minutos em fogo baixo.|Molho de tomate
Escorra a água do macarrão com cuidado. Misture com o molho.|
# Arroz, feijão e ovo|refeicao rapido|15|ovoArroz|arroz 4, feijao 1, ovos 1, azeite 1|Arroz 4 col, Feijão 1 con, Ovos 1 un, Óleo 1 cha, Sal 1 pit
Esta receita usa arroz e feijão já cozidos. Se não tiver, escolha outra comida: o feijão demora.|Arroz,Feijão
Aqueça o feijão numa panela pequena, em fogo baixo.|Feijão
Aqueça o arroz.|Arroz
Aqueça o óleo na frigideira. Ponha o ovo e o sal. Frite até a gema ficar firme.|Óleo,Ovos,Sal
# Arroz, ovo e abóbora refogada|refeicao rapido|20|ovoArroz|arroz 4, ovos 1, legumes 3, azeite 1|Arroz 4 col, Ovos 1 un, Abóbora 1 xic, Alho 1 den, Óleo 2 cha, Sal 1 pit
Esta receita usa arroz já cozido. Se não tiver, cozinhe antes: leva uns 20 minutos a mais.|Arroz
Pique a abóbora em cubos pequenos. Pique o alho.|Abóbora,Alho
Aqueça metade do óleo na frigideira. Ponha o alho, a abóbora e o sal. Tampe por 10 minutos, em fogo baixo.|Óleo,Alho,Abóbora,Sal
Aqueça o arroz.|Arroz
Em outra frigideira, ponha o resto do óleo e frite o ovo até a gema ficar firme.|Óleo,Ovos
# Arroz e feijão com cenoura|refeicao|20|ovoArroz|arroz 4, feijao 1, legumes 3, azeite 1|Arroz 4 col, Feijão 1 con, Cenoura 1 un, Alho 1 den, Óleo 1 cha, Sal 1 pit
Esta receita usa arroz e feijão já cozidos. Se não tiver, escolha outra comida: o feijão demora.|Arroz,Feijão
Descasque a cenoura e corte em rodelas finas. Pique o alho.|Cenoura,Alho
Aqueça o óleo na frigideira. Ponha o alho, a cenoura e o sal. Tampe por 8 minutos, em fogo baixo.|Óleo,Alho,Cenoura,Sal
Aqueça o arroz e o feijão. Monte o prato.|Arroz,Feijão
# Omelete de queijo e tomate|rapido leve|10|omelete|ovos 2, queijo 1, salada .5, azeite 1|Ovos 2 un, Queijo mussarela 1 fat, Tomate .5 un, Óleo 1 cha, Sal 1 pit
Pique o tomate. Quebre os ovos numa tigela, ponha o sal e bata com um garfo.|Tomate,Ovos,Sal
Aqueça o óleo na frigideira, em fogo baixo. Despeje os ovos.|Óleo
Quando a parte de cima firmar, ponha o queijo e o tomate em uma metade.|Queijo mussarela,Tomate
Dobre a outra metade por cima. Espere 1 minuto e sirva.|
# Ovos mexidos com tomate|rapido leve|10|omelete|ovos 2, salada .5, azeite 1|Ovos 2 un, Tomate 1 un, Cebola .25 un, Óleo 1 cha, Sal 1 pit
Pique o tomate e a cebola.|Tomate,Cebola
Aqueça o óleo na frigideira. Mexa a cebola e o tomate por 3 minutos.|Óleo,Cebola,Tomate
Ponha os ovos e o sal. Mexa em fogo baixo até firmar.|Ovos,Sal
# Pão com ovo e queijo|rapido lanche|8|pao|pao 1, ovos 1, queijo 1, azeite 1|Pão de forma 2 fat, Ovos 1 un, Queijo mussarela 1 fat, Óleo 1 cha, Sal 1 pit
Aqueça o óleo na frigideira. Ponha o ovo e o sal. Mexa até firmar.|Óleo,Ovos,Sal
Ponha o ovo e o queijo entre as fatias de pão.|Pão de forma,Queijo mussarela
Aqueça o pão na frigideira, 1 minuto de cada lado, até o queijo derreter.|
# Sopa de legumes|leve refeicao|35|sopa|sopa 2, azeite 1|Batata 1 un, Cenoura .5 un, Chuchu .5 un, Cebola .25 un, Alho 1 den, Óleo 1 cha, Sal 1 pit
Descasque e pique a batata, a cenoura e o chuchu. Pique a cebola e o alho.|Batata,Cenoura,Chuchu,Cebola,Alho
Aqueça o óleo na panela. Mexa a cebola e o alho por 2 minutos.|Óleo,Cebola,Alho
Junte os legumes e o sal. Ponha água até cobrir.|Batata,Cenoura,Chuchu,Sal
Cozinhe por 25 minutos em fogo médio. Está pronto quando o garfo entrar fácil.|
# Batata recheada com queijo|refeicao|40|batata|batata 6, queijo 2, salada .5|Batata 2 un, Queijo mussarela 2 fat, Tomate .5 un, Sal 1 pit
Lave as batatas. Cozinhe inteiras em água com sal por 25 minutos.|Batata,Sal
Corte cada batata ao meio. Ponha o queijo e o tomate picado.|Queijo mussarela,Tomate
Leve ao forno por 10 minutos, até o queijo derreter.|
# Vitamina de banana com aveia|lanche rapido semfogo|5|copo|leite 1, banana 1, aveia 2|Banana 1 un, Leite 200 ml, Aveia 2 col
Descasque a banana e corte em pedaços.|Banana
Ponha tudo no liquidificador. Bata por 1 minuto.|Banana,Leite,Aveia
Sirva na hora.|
# Iogurte com banana e aveia|lanche leve rapido semfogo|3|banana|iogurte 1, banana 1, aveia 2|Iogurte 1 pot, Banana 1 un, Aveia 2 col
Descasque a banana e corte em rodelas.|Banana
Misture com o iogurte e ponha a aveia por cima.|Iogurte,Aveia
# Banana amassada com aveia|lanche leve rapido semfogo|3|banana|banana 1, aveia 2|Banana 1 un, Aveia 2 col
Descasque a banana. Amasse com um garfo no prato.|Banana
Ponha a aveia por cima.|Aveia
# Pão com queijo e tomate|lanche rapido semfogo|5|pao|pao 1, queijo 1, salada .5|Pão de forma 2 fat, Queijo mussarela 1 fat, Tomate .5 un
Lave o tomate e corte em rodelas.|Tomate
Ponha o queijo e o tomate entre as fatias de pão.|Pão de forma,Queijo mussarela,Tomate
Está pronto. Pode comer.|
# Maçã com aveia|lanche leve semfogo|3|maca|fruta 1, aveia 2|Maçã 1 un, Aveia 2 col
Lave a maçã e corte em pedaços.|Maçã
Ponha a aveia por cima.|Aveia
# Maçã com canela|lanche leve|6|maca|fruta 1|Maçã 1 un, Canela 1 pit
Lave a maçã e corte em fatias.|Maçã
Aqueça na frigideira por 3 minutos, em fogo baixo.|
Ponha a canela e sirva.|Canela''';

Receita _ler(String bloco) {
  final l = bloco.trim().split('\n'), c = l.first.split('|'), item = RegExp(r'^(.+) ([\d.]+)(?: (\w+))?$');
  Iterable<RegExpMatch> itens(String t) => t.split(', ').map((x) => item.firstMatch(x)!);
  final tipos = c[1].split(' ').toSet();
  final passos = [for (final p in l.skip(1)) (p.split('|')[0], [for (final u in p.split('|')[1].split(',')) if (u.isNotEmpty) chaveDe(u)])];
  return Receita(c[0], {for (final m in itens(c[4])) m[1]!: double.parse(m[2]!)}, int.parse(c[2]), [for (final p in passos) p.$1],
      leve: tipos.contains('leve') || tipos.contains('lanche'),
      guia: Guia(tipos, {for (final m in itens(c[5])) chaveDe(m[1]!): (double.parse(m[2]!), m[3]!)}, passos, c[3]));
}

final receitasBase = <Receita>[for (final b in _livro.split('# ')) if (b.trim().isNotEmpty) _ler(b)];
