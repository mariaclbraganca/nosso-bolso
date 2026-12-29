/// A tabela de alimentos: medida caseira, gramas de cada medida, grupo, o que contém e as palavras
/// que a pessoa usa para falar dele.
library;

import 'frutas.dart';

enum Grupo {
  feijao('Feijão', 'feijao'),
  graos('Arroz, pão e raízes', 'graos'),
  verde('Verduras e legumes', 'folha'),
  fruta('Frutas', 'fruta'),
  proteina('Carnes, ovos e leite', 'ovo');

  const Grupo(this.nome, this.icone);
  final String nome, icone;
}

class Alimento {
  const Alimento(this.nome, this.uma, this.varias, this.passo, this.peso, this.energia, this.grupo, this.palavras, {this.tem = const [], this.despensa, this.padrao = 1});
  final String nome, uma, varias, palavras;
  final double passo;

  /// Gramas e energia de uma medida. O peso é aproximado, no prato e já cozido.
  final int peso, energia;
  final Grupo? grupo;

  /// O que contém, para quem evita.
  final List<String> tem;

  /// Item da despensa a que pertence.
  final String? despensa;
  final double padrao;
}

const _tabela = <String, Alimento>{
  'arroz': Alimento('Arroz', 'colher', 'colheres', 1, 25, 32, Grupo.graos, 'arroz', despensa: 'arroz', padrao: 4),
  'feijao': Alimento('Feijão', 'concha', 'conchas', .5, 100, 85, Grupo.feijao, 'feijao|feijoada|lentilha|grao de bico', despensa: 'feijao'),
  'macarrao': Alimento('Macarrão', 'pegador', 'pegadores', 1, 110, 170, Grupo.graos, 'macarrao|massa|espaguete', tem: ['gluten']),
  'pao': Alimento('Pão', 'unidade', 'unidades', .5, 50, 140, Grupo.graos, 'pao|paes|torrada', tem: ['gluten']),
  'batata': Alimento('Batata ou mandioca', 'colher', 'colheres', 1, 35, 30, Grupo.graos, 'batata|mandioca|aipim|macaxeira|pure|inhame', padrao: 3),
  'aveia': Alimento('Aveia', 'colher', 'colheres', 1, 15, 55, Grupo.graos, 'aveia|granola', tem: ['gluten'], despensa: 'aveia', padrao: 2),
  'farofa': Alimento('Farofa', 'colher', 'colheres', 1, 15, 60, Grupo.graos, 'farofa|farinha', padrao: 2),
  'salada': Alimento('Salada', 'pires', 'pires', .5, 50, 25, Grupo.verde, 'salada|alface|tomate|couve|rucula|folhas', despensa: 'legumes'),
  'legumes': Alimento('Legumes', 'colher', 'colheres', 1, 25, 14, Grupo.verde, 'legumes|legume|cenoura|brocolis|abobora|abobrinha|chuchu|beterraba|vagem|quiabo', despensa: 'legumes', padrao: 3),
  'sopa': Alimento('Sopa de legumes', 'concha', 'conchas', 1, 130, 60, Grupo.verde, 'sopa|caldo', despensa: 'legumes'),
  'banana': Alimento('Banana', 'unidade', 'unidades', .5, 90, 90, Grupo.fruta, 'banana', despensa: 'fruta'),
  'fruta': Alimento('Fruta', 'porção', 'porções', .5, 140, 70, Grupo.fruta, 'fruta|salada de fruta|salada de frutas', despensa: 'fruta'),
  ...frutas,
  'frango': Alimento('Frango', 'filé', 'filés', .5, 100, 160, Grupo.proteina, 'frango|peito', tem: ['carne'], despensa: 'frango'),
  'carne': Alimento('Carne', 'bife', 'bifes', .5, 100, 220, Grupo.proteina, 'carne|bife|picanha|carne moida|porco|linguica', tem: ['carne']),
  'peixe': Alimento('Peixe', 'filé', 'filés', .5, 120, 150, Grupo.proteina, 'peixe|tilapia|sardinha|atum|camarao', tem: ['peixe']),
  'ovos': Alimento('Ovo', 'unidade', 'unidades', 1, 50, 75, Grupo.proteina, 'ovo|omelete', tem: ['ovo'], despensa: 'ovos'),
  'queijo': Alimento('Queijo', 'fatia', 'fatias', 1, 20, 70, Grupo.proteina, 'queijo|mussarela|requeijao', tem: ['leite']),
  'iogurte': Alimento('Iogurte', 'pote', 'potes', .5, 170, 110, Grupo.proteina, 'iogurte|coalhada', tem: ['leite'], despensa: 'iogurte'),
  'leite': Alimento('Leite ou café com leite', 'xícara', 'xícaras', .5, 150, 80, Grupo.proteina, 'leite|vitamina', tem: ['leite']),
  'azeite': Alimento('Óleo, azeite ou molho', 'fio', 'fios', 1, 5, 45, null, 'azeite|oleo|oleo de coco|molho|manteiga|maionese'),
  'cafe': Alimento('Café', 'xícara', 'xícaras', 1, 50, 5, null, 'cafe'),
  'doce': Alimento('Doce ou bolo', 'pedaço', 'pedaços', .5, 60, 220, null, 'bolo|doce|chocolate|sorvete|pudim|geleia|torta', tem: ['gluten', 'leite', 'ovo']),
  'suco': Alimento('Suco ou refrigerante', 'copo', 'copos', .5, 240, 110, null, 'suco|agua de coco|refrigerante|refri|coca|cerveja'),
  'pizza': Alimento('Pizza ou lanche', 'pedaço', 'pedaços', .5, 110, 280, Grupo.graos, 'pizza|hamburguer|sanduiche|pastel|coxinha|esfiha', tem: ['gluten', 'leite']),
};

/// A tabela mais as comidas com nome próprio que a pessoa já registrou.
final alimentos = <String, Alimento>{..._tabela};
