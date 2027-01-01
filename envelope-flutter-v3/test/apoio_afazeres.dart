/// Casa inventada: Ana (u1, quem usa), Léo (u2) e Bia (u3).
String chave(String texto) => 'af-${texto.hashCode.toRadixString(16).padLeft(8, '0')}';

Map<String, dynamic> item(String texto, {String dia = '', List<String> quem = const ['u1'], String de = 'u1', List<String> ok = const [], List<String> nao = const [], bool imp = false, String st = 'a', String em = ''}) =>
    {'chave': chave(texto), 'texto': texto, 'dia': dia, 'quem': quem, 'de': de, 'ok': ok, 'nao': nao, 'imp': imp, 'st': st, 'em': em};

Map<String, dynamic> casaInventada(List<Map<String, dynamic>> itens, {List<String> antes = const [], int outros = 5}) => {
      'eu': 'u1', 'itens': itens, 'dias_antes': antes, 'outros_no_mes': outros,
      'moradores': [{'id': 'u1', 'nome': 'Ana'}, {'id': 'u2', 'nome': 'Léo'}, {'id': 'u3', 'nome': 'Bia'}],
    };
