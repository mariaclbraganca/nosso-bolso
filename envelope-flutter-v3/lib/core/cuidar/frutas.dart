/// Cada fruta com o próprio nome, peso e energia. Energia pela tabela TACO; o
/// que ela não traz (cereja, mirtilo, lichia, pitaya, nectarina, passa e ameixa
/// seca) é aproximado. O peso é só da parte que se come.
library;

import 'alimentos_tabela.dart';

const _u = 'unidade', _us = 'unidades', _f = 'fatia', _fs = 'fatias', _g = Grupo.fruta;

const frutas = <String, Alimento>{
  'maca': Alimento('Maçã', _u, _us, .5, 130, 73, _g, 'maca', despensa: 'fruta'),
  'laranja': Alimento('Laranja', _u, _us, .5, 180, 67, _g, 'laranja', despensa: 'fruta'),
  'mamao': Alimento('Mamão', _f, _fs, .5, 155, 70, _g, 'mamao|mamoes|papaia|papaya', despensa: 'fruta'),
  'manga': Alimento('Manga', _f, _fs, .5, 70, 36, _g, 'manga', despensa: 'fruta', padrao: 2),
  'uva': Alimento('Uva', _u, _us, 1, 6, 3, _g, 'uva', despensa: 'fruta', padrao: 20),
  'melancia': Alimento('Melancia', _f, _fs, .5, 205, 68, _g, 'melancia', despensa: 'fruta'),
  'melao': Alimento('Melão', _f, _fs, .5, 120, 35, _g, 'melao|meloes', despensa: 'fruta'),
  'abacaxi': Alimento('Abacaxi', _f, _fs, .5, 75, 36, _g, 'abacaxi', despensa: 'fruta', padrao: 2),
  'morango': Alimento('Morango', _u, _us, 1, 12, 4, _g, 'morango', despensa: 'fruta', padrao: 10),
  'pera': Alimento('Pera', _u, _us, .5, 130, 69, _g, 'pera', despensa: 'fruta'),
  'abacate': Alimento('Abacate', _u, _us, .5, 400, 384, _g, 'abacate|avocado', despensa: 'fruta', padrao: .5),
  'goiaba': Alimento('Goiaba', _u, _us, .5, 130, 70, _g, 'goiaba', despensa: 'fruta'),
  'tangerina': Alimento('Tangerina', _u, _us, .5, 135, 51, _g, 'tangerina|mexerica|bergamota|ponkan|pokan', despensa: 'fruta'),
  'ameixa': Alimento('Ameixa', _u, _us, .5, 60, 32, _g, 'ameixa', despensa: 'fruta', padrao: 2),
  'pessego': Alimento('Pêssego', _u, _us, .5, 110, 40, _g, 'pessego', despensa: 'fruta'),
  'nectarina': Alimento('Nectarina', _u, _us, .5, 120, 53, _g, 'nectarina', despensa: 'fruta'),
  'kiwi': Alimento('Kiwi', _u, _us, .5, 75, 38, _g, 'kiwi|quiui', despensa: 'fruta'),
  'maracuja': Alimento('Maracujá', _u, _us, .5, 50, 34, _g, 'maracuja', despensa: 'fruta'),
  'caqui': Alimento('Caqui', _u, _us, .5, 110, 78, _g, 'caqui', despensa: 'fruta'),
  'figo': Alimento('Figo', _u, _us, .5, 50, 21, _g, 'figo', despensa: 'fruta', padrao: 2),
  'acerola': Alimento('Acerola', _u, _us, 1, 8, 3, _g, 'acerola', despensa: 'fruta', padrao: 10),
  'jabuticaba': Alimento('Jabuticaba', _u, _us, 1, 5, 3, _g, 'jabuticaba|jaboticaba', despensa: 'fruta', padrao: 20),
  'cereja': Alimento('Cereja', _u, _us, 1, 7, 4, _g, 'cereja', despensa: 'fruta', padrao: 10),
  'mirtilo': Alimento('Mirtilo', 'colher', 'colheres', 1, 15, 9, _g, 'mirtilo|blueberry', despensa: 'fruta', padrao: 3),
  'lichia': Alimento('Lichia', _u, _us, 1, 10, 7, _g, 'lichia', despensa: 'fruta', padrao: 8),
  'pitaya': Alimento('Pitaya', _u, _us, .5, 200, 100, _g, 'pitaya|pitaia', despensa: 'fruta', padrao: .5),
  'carambola': Alimento('Carambola', _u, _us, .5, 100, 46, _g, 'carambola', despensa: 'fruta'),
  'jaca': Alimento('Jaca', 'gomo', 'gomos', 1, 25, 22, _g, 'jaca', despensa: 'fruta', padrao: 4),
  'coco': Alimento('Coco', 'pedaço', 'pedaços', .5, 20, 81, _g, 'coco'),
  'ameixaseca': Alimento('Ameixa seca', _u, _us, 1, 8, 19, _g, 'ameixa seca|ameixas secas', padrao: 3),
  'passa': Alimento('Uva-passa', 'colher', 'colheres', 1, 10, 30, _g, 'uva passa|uvas passa|uvas passas|uva-passa|uvas-passas|passas'),
};

/// "Fruta" sem nome continua valendo para o que foi guardado antes e para a
/// foto em que não dá para saber qual é. Banana sempre teve o nome dela.
bool frutaComNome(String k) => k == 'banana' || frutas.containsKey(k);

/// Quem pede "fruta" aceita qualquer uma.
bool serveDe(String pedido, String k) => k == pedido || (pedido == 'fruta' && frutas.containsKey(k));

/// "1 cacho de uva", "1 caixinha de morango": gramas do que não se conta um a um.
int? gramasDoMonte(String k, String limpo) => switch (k) {
      'uva' when limpo.contains('cacho') => 130,
      'morango' when RegExp(r'caixinha|bandeja').hasMatch(limpo) => 250,
      _ => null,
    };
