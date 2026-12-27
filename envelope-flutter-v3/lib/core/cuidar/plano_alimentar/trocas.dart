/// Trocas do plano: 1 porção de cada comida do mesmo grupo vale mais ou menos
/// o mesmo. Gramas conferidos com a tabela TACO; macarrão, leite líquido,
/// tapioca e grão-de-bico cozido são aproximados, porque ela não traz.
library;

enum GrupoTroca {
  arroz('Arroz, raízes e massas', 65, 1.3, 0xFF6B3FA0),
  pao('Pães, tapioca e aveia', 75, 2.2, 0xFFA3341F),
  feijao('Feijões', 40, 2.4, 0xFF8A5A00),
  carne('Carnes, peixes e ovos', 78, 12, 0xFF1D5F99),
  leite('Leite, iogurte e queijo', 90, 5.5, 0xFF0B6E7F),
  fruta('Frutas', 68, .8, 0xFFB3265E),
  verde('Verduras e legumes', 20, 1, 0xFF0C6B58),
  gordura('Azeite e castanhas', 45, .5, 0xFF5D6B1E);

  const GrupoTroca(this.nome, this.kcal, this.proteina, this.cor);
  final String nome;
  final int kcal, cor;
  final double proteina;
}

class Troca {
  const Troca(this.nome, this.grupo, this.um, this.varios, this.porPorcao, this.gramas, this.marcas, {this.proteina, this.liquido = false});
  final String nome, um, varios, marcas;
  final GrupoTroca grupo;

  /// Quantas medidas de casa e quantos gramas fazem uma porção.
  final double porPorcao;
  final int gramas;
  final double? proteina;
  final bool liquido;

  double get proteinaDaPorcao => proteina ?? grupo.proteina;
  bool tem(String marca) => marcas.split(' ').contains(marca);
}

const _cs = 'colher de sopa', _css = 'colheres de sopa', _u = 'unidade', _us = 'unidades', _f = 'fatia', _fs = 'fatias', _p = 'pedaço pequeno', _ps = 'pedaços pequenos', _m = 'palma da mão', _ms = 'palmas da mão';
const _a = GrupoTroca.arroz, _b = GrupoTroca.pao, _c = GrupoTroca.carne, _l = GrupoTroca.leite, _r = GrupoTroca.fruta, _g = GrupoTroca.gordura, _e = GrupoTroca.feijao;

const trocas = <String, Troca>{
  'arroz': Troca('Arroz', _a, _cs, _css, 2, 50, ''),
  'batata': Troca('Batata cozida', _a, 'unidade pequena', 'unidades pequenas', 1, 125, 'mole'),
  'batatadoce': Troca('Batata-doce cozida', _a, 'rodela', 'rodelas', 3, 85, 'mole'),
  'mandioca': Troca('Mandioca cozida', _a, _p, _ps, 1, 50, 'mole'),
  'macarrao': Troca('Macarrão', _a, 'pegador', 'pegadores', .5, 45, 'gluten'),
  'cuscuz': Troca('Cuscuz de milho', _a, _cs, _css, 2.5, 55, ''),
  'polenta': Troca('Polenta', _a, _cs, _css, 2, 65, 'mole'),
  'pao': Troca('Pão francês', _b, _u, _us, .5, 25, 'gluten'),
  'forma': Troca('Pão de forma', _b, _f, _fs, 1, 28, 'gluten'),
  'tapioca': Troca('Tapioca (goma)', _b, _cs, _css, 2, 30, ''),
  'aveia': Troca('Aveia', _b, _cs, _css, 1.5, 20, 'gluten mole'),
  'feijao': Troca('Feijão', _e, 'concha', 'conchas', .5, 50, ''),
  'lentilha': Troca('Lentilha', _e, 'concha', 'conchas', .5, 45, ''),
  'grao': Troca('Grão-de-bico', _e, _cs, _css, 2, 25, ''),
  'ervilha': Troca('Ervilha', _e, _cs, _css, 2.5, 50, ''),
  'frango': Troca('Frango', _c, _m, _ms, .5, 50, 'bicho', proteina: 16),
  'bife': Troca('Carne sem gordura', _c, _p, _ps, 1, 35, 'bicho vermelha', proteina: 12.5),
  'moida': Troca('Carne moída', _c, _cs, _css, 2, 38, 'bicho vermelha', proteina: 10),
  'porco': Troca('Lombo de porco', _c, _p, _ps, 1, 38, 'bicho vermelha', proteina: 13.5),
  'peixe': Troca('Filé de peixe', _c, _m, _ms, .5, 62, 'bicho peixe', proteina: 16),
  'sardinha': Troca('Sardinha', _c, _u, _us, 1, 48, 'bicho peixe cheiro', proteina: 15.5),
  'ovo': Troca('Ovo', _c, _u, _us, 1, 50, 'ovo', proteina: 6.6),
  'leite': Troca('Leite', _l, 'copo pequeno', 'copos pequenos', 1, 150, 'leite', liquido: true),
  'iogurte': Troca('Iogurte natural', _l, 'pote', 'potes', 1, 170, 'leite mole'),
  'minas': Troca('Queijo minas fresco', _l, _f, _fs, 1, 35, 'leite'),
  'mussarela': Troca('Queijo mussarela', _l, _f, _fs, 1.5, 28, 'leite'),
  'requeijao': Troca('Requeijão', _l, _cs, _css, 1, 35, 'leite mole'),
  'banana': Troca('Banana', _r, _u, _us, 1, 70, 'mole'),
  'maca': Troca('Maçã', _r, _u, _us, 1, 120, ''),
  'laranja': Troca('Laranja', _r, _u, _us, 1, 180, ''),
  'mamao': Troca('Mamão', _r, _f, _fs, 1, 155, 'mole'),
  'melancia': Troca('Melancia', _r, _f, _fs, 1, 205, ''),
  'manga': Troca('Manga', _r, _f, _fs, 2, 135, 'mole'),
  'abacaxi': Troca('Abacaxi', _r, _f, _fs, 2, 145, ''),
  'uva': Troca('Uva', _r, 'cacho pequeno', 'cachos pequenos', 1, 130, ''),
  'goiaba': Troca('Goiaba', _r, _u, _us, 1, 130, ''),
  'tangerina': Troca('Tangerina', _r, _u, _us, 1, 175, ''),
  'salada': Troca('Salada de folhas e tomate', GrupoTroca.verde, 'prato raso', 'pratos rasos', .5, 0, 'cru'),
  'legumes': Troca('Legumes cozidos', GrupoTroca.verde, _cs, _css, 3, 0, 'cozido'),
  'azeite': Troca('Azeite', _g, 'colher de sobremesa', 'colheres de sobremesa', 1, 5, '', liquido: true),
  'castanha': Troca('Castanha de caju', _g, _u, _us, 4, 8, 'amend'),
  'amendoim': Troca('Amendoim torrado', _g, _cs, _css, .5, 8, 'amend'),
  'abacate': Troca('Abacate', _g, _cs, _css, 1.5, 47, 'mole'),
};

/// "6 colheres de sopa (150 g)". Os gramas somem para quem sofre com números.
String medidaTroca(String k, int porcoes, {bool semGramas = false}) {
  final t = trocas[k]!, n = ((porcoes * t.porPorcao * 2).round() / 2).clamp(.5, 99), i = n.floor(), meio = n - i >= .5;
  final quanto = i == 0 ? '½' : meio ? '$i e ½' : '$i';
  final peso = t.gramas == 0 || semGramas ? '' : ' (${(t.gramas * porcoes / 5).round() * 5} ${t.liquido ? 'ml' : 'g'})';
  return '$quanto ${n > 1 ? t.varios : t.um}$peso';
}
