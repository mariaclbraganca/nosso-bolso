/// Os alimentos da despensa, com o nome simples que a família usa. As chaves
/// são as mesmas do servidor (ia_cuidar/alimentos_casa.py).
library;

import '../alimentos.dart';

const gruposComida = {
  'verde': 'Verduras e legumes', 'fruta': 'Frutas', 'carne': 'Carnes e ovos', 'leite': 'Leite e queijo', 'padaria': 'Pães, massas e biscoitos',
  'graos': 'Arroz e grãos', 'tempero': 'Temperos e molhos', 'bebida': 'Bebidas', 'novo': 'Alimentos novos',
};

class Comida {
  const Comida(this.nome, this.grupo, this.prato, this.uso, this.vem, this.um, this.varios, this.estraga, this.peso, this.plural);
  final String nome, grupo;

  /// Alimento do prato a que pertence; vazio quando não entra na conta do dia.
  final String prato;

  /// Uso de 1 pessoa em 7 dias e quanto vem em cada um, em g, ml ou unidades.
  final double uso, vem;
  final String um, varios, plural;

  /// Dias até estragar (0 = dura bastante) e peso de um, para dizer "perto de 13 batatas".
  final int estraga, peso;
}

String chaveDe(String nome) => limpar(nome).replaceAll(RegExp('[^a-z0-9]+'), '-').replaceAll(RegExp(r'^-+|-+$'), '');

// nome | grupo | prato | uso | vem | um/vários | estraga | peso de um | plural
const _tabela = '''
Tomate|verde|salada|376|500|kg/kg|7|150|tomates
Alface|verde|salada|.5|1|pé/pés|5
Batata|verde|batata|307|500|kg/kg|20|150|batatas
Batata-doce|verde|batata|150|500|kg/kg|15|250|batatas-doces
Cebola|verde||150|500|kg/kg|30|130|cebolas
Alho|verde||20|50|cabeça/cabeças|45
Cenoura|verde|legumes|200|500|kg/kg|14|100|cenouras
Abobrinha|verde|legumes|200|500|kg/kg|7|200|abobrinhas
Repolho|verde|salada|.25|1|repolho/repolhos|14
Couve|verde|salada|.5|1|maço/maços|5
Chuchu|verde|legumes|150|500|kg/kg|10|250|chuchus
Beterraba|verde|legumes|100|500|kg/kg|14|150|beterrabas
Brócolis|verde|legumes|.5|1|maço/maços|5
Couve-flor|verde|legumes|.25|1|couve-flor/couves-flores|7
Pepino|verde|salada|150|500|kg/kg|7|200|pepinos
Abóbora|verde|legumes|250|500|kg/kg|7
Vagem|verde|legumes|100|500|kg/kg|7
Inhame|verde|batata|100|500|kg/kg|15|150|inhames
Mandioca|verde|batata|200|500|kg/kg|5
Milho verde|verde|legumes|.5|1|lata/latas|0
Banana|fruta|banana|500|500|kg/kg|6|120|bananas
Maçã|fruta|maca|300|500|kg/kg|20|150|maçãs
Manga|fruta|manga|250|500|kg/kg|6|400|mangas
Laranja|fruta|laranja|400|500|kg/kg|14|180|laranjas
Limão|fruta||120|500|kg/kg|20|90|limões
Goiaba|fruta|goiaba|150|500|kg/kg|5|150|goiabas
Maracujá|fruta|maracuja|150|500|kg/kg|10|150|maracujás
Mamão|fruta|mamao|250|500|kg/kg|6
Uva|fruta|uva|150|500|caixa de 500 g/caixas de 500 g|7
Abacate|fruta|abacate|.5|1|abacate/abacates|5
Abacaxi|fruta|abacaxi|.25|1|abacaxi/abacaxis|6
Melancia|fruta|melancia|.15|1|melancia/melancias|7
Pêssego|fruta|pessego|120|500|kg/kg|6|120|pêssegos
Ameixa|fruta|ameixa|100|500|kg/kg|7|60|ameixas
Fruta congelada|fruta|fruta|100|1000|pacote de 1 kg/pacotes de 1 kg|0
Ovos|carne|ovos|6|12|dúzia/dúzias|28
Frango|carne|frango|400|1000|pacote de 1 kg/pacotes de 1 kg|0
Carne bovina|carne|carne|400|1000|pacote de 1 kg/pacotes de 1 kg|0
Peixe|carne|peixe|200|500|pacote de 500 g/pacotes de 500 g|0
Linguiça|carne|carne|100|500|pacote de 500 g/pacotes de 500 g|0
Almôndega|carne|carne|100|500|pacote de 500 g/pacotes de 500 g|0
Salsicha|carne|carne|80|500|pacote de 500 g/pacotes de 500 g|0
Leite|leite|leite|778|1000|caixa de 1 litro/caixas de 1 litro|0
Queijo mussarela|leite|queijo|80|200|pacote de 200 g/pacotes de 200 g|10
Iogurte|leite|iogurte|3|1|potinho/potinhos|20
Creme de leite|leite||.5|1|caixinha/caixinhas|0
Leite condensado|leite||.25|1|caixinha/caixinhas|0
Margarina|leite||50|500|pote de 500 g/potes de 500 g|0
Manteiga|leite||50|200|pote de 200 g/potes de 200 g|0
Bebida láctea|leite|leite|300|1000|garrafa de 1 litro/garrafas de 1 litro|20
Pão francês|padaria|pao|7|1|pão/pães|2
Pão de forma|padaria|pao|.3|1|pacote/pacotes|7
Pão de queijo|padaria|pao|100|400|pacote de 400 g/pacotes de 400 g|0
Macarrão|padaria|macarrao|120|500|pacote de 500 g/pacotes de 500 g|0
Macarrão instantâneo|padaria|macarrao|.5|1|pacote/pacotes|0
Biscoito|padaria|doce|.5|1|pacote/pacotes|0
Rosquinha|padaria|doce|.3|1|pacote/pacotes|0
Broa|padaria|doce|.3|1|pacote/pacotes|7
Batata palha|padaria||40|120|pacote de 120 g/pacotes de 120 g|0
Mistura para bolo|padaria|doce|.2|1|pacote/pacotes|0
Arroz|graos|arroz|500|1000|pacote de 1 kg/pacotes de 1 kg|0
Feijão|graos|feijao|250|1000|pacote de 1 kg/pacotes de 1 kg|0
Lentilha|graos|feijao|100|500|pacote de 500 g/pacotes de 500 g|0
Aveia|graos|aveia|80|200|pacote de 200 g/pacotes de 200 g|0
Milho de pipoca|graos||50|500|pacote de 500 g/pacotes de 500 g|0
Amido de milho|graos||15|200|caixa de 200 g/caixas de 200 g|0
Farinha de trigo|graos||60|1000|pacote de 1 kg/pacotes de 1 kg|0
Açúcar|graos||150|1000|pacote de 1 kg/pacotes de 1 kg|0
Molho de tomate|tempero|azeite|230|300|pacote de 300 g/pacotes de 300 g|0
Óleo|tempero|azeite|100|900|garrafa/garrafas|0
Azeite|tempero|azeite|40|500|garrafa/garrafas|0
Sal|tempero||25|1000|pacote de 1 kg/pacotes de 1 kg|0
Orégano|tempero||2|10|pacotinho/pacotinhos|0
Páprica|tempero||2|30|potinho/potinhos|0
Canela|tempero||2|30|potinho/potinhos|0
Adoçante|tempero||.05|1|frasco/frascos|0
Fermento|tempero||5|100|potinho/potinhos|0
Café|bebida|cafe|80|500|pacote de 500 g/pacotes de 500 g|0
Suco|bebida|suco|500|1000|caixa de 1 litro/caixas de 1 litro|0
Refrigerante|bebida|suco|500|2000|garrafa de 2 litros/garrafas de 2 litros|0
Refresco em pó|bebida|suco|1|1|pacotinho/pacotinhos|0
Achocolatado|bebida||50|400|pote de 400 g/potes de 400 g|0''';

final comidas = <String, Comida>{
  for (final l in _tabela.split('\n'))
    if (l.split('|') case final p)
      chaveDe(p[0]): Comida(p[0], p[1], p[2], double.parse(p[3]), double.parse(p[4]), p[5].split('/')[0], p[5].split('/')[1], int.parse(p[6]),
          p.length > 7 ? int.parse(p[7]) : 0, p.length > 8 ? p[8] : ''),
};

/// Nomes que combinam com o que a pessoa começou a escrever.
List<MapEntry<String, String>> parecidas(String texto, Map<String, String> nomes, {Iterable<String> fora = const [], int quantas = 6}) {
  final q = limpar(texto).trim();
  if (q.isEmpty) return const [];
  bool serve(String n) => limpar(n).startsWith(q) || limpar(n).split(RegExp('[ -]')).any((p) => p.startsWith(q));
  final l = [for (final e in nomes.entries) if (!fora.contains(e.key) && serve(e.value)) e]
    ..sort((a, b) => (limpar(b.value).startsWith(q) ? 1 : 0) - (limpar(a.value).startsWith(q) ? 1 : 0));
  return l.take(quantas).toList();
}

/// Os alimentos ditos numa frase: "comprei frango, tomate e pão francês".
List<String> comidasDaFrase(String frase, Map<String, String> nomes) {
  var t = ' ${limpar(frase).replaceAll(RegExp('[^a-z0-9]+'), ' ')} ';
  final ordem = nomes.entries.toList()..sort((a, b) => b.value.length.compareTo(a.value.length));
  final achou = <String>[];
  for (final e in ordem) {
    final n = limpar(e.value).replaceAll(RegExp('[^a-z0-9]+'), ' ').trim();
    final r = RegExp(' ${RegExp.escape(n.endsWith('s') ? n.substring(0, n.length - 1) : n)}(s|es)?(?= )');
    if (!r.hasMatch(t)) continue;
    achou.add(e.key);
    t = t.replaceAll(r, ' ');
  }
  if (!achou.contains('carne-bovina') && RegExp(r' (carne|bife|patinho|acem) ').hasMatch(t)) achou.add('carne-bovina');
  if (!achou.contains('queijo-mussarela') && RegExp(r' (queijo|mussarela) ').hasMatch(t)) achou.add('queijo-mussarela');
  return achou;
}
