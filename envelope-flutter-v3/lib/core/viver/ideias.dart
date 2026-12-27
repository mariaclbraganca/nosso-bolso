/// Ideias de lazer que não custam nada, por tempo, companhia e lugar.
library;

class Ideia {
  const Ideia(this.nome, this.minutos, {this.comAlguem = false, this.fora = false});
  final String nome;
  final int minutos;
  final bool comAlguem, fora;
  String get duracao => tempos[minutos]!;
}

const tempos = {15: 'Uns 15 minutos', 60: 'Mais ou menos 1 hora', 180: 'A tarde toda'};

const ideias = [
  Ideia('Ouvir um disco inteiro, sem mexer no celular', 60), Ideia('Tomar sol na porta de casa', 15, fora: true), Ideia('Dançar três músicas na sala', 15, comAlguem: true),
  Ideia('Desenhar qualquer coisa, sem precisar ficar bonito', 15), Ideia('Olhar fotos antigas juntos', 15, comAlguem: true), Ideia('Tomar um café na varanda, conversando', 15, comAlguem: true),
  Ideia('Ver um filme com pipoca', 180, comAlguem: true), Ideia('Fazer um bolo juntos', 60, comAlguem: true), Ideia('Jogar cartas ou dominó', 60, comAlguem: true),
  Ideia('Ler algumas páginas de um livro', 15), Ideia('Ir a uma praça com uma toalha e um lanche', 180, comAlguem: true, fora: true), Ideia('Ver o pôr do sol', 60, comAlguem: true, fora: true),
  Ideia('Andar por uma rua que você não conhece', 60, fora: true), Ideia('Visitar uma feira de rua', 180, comAlguem: true, fora: true), Ideia('Ir a um parque e deitar na grama', 180, fora: true),
  Ideia('Tomar um banho demorado com música', 60), Ideia('Olhar o céu à noite, sem pressa', 15, comAlguem: true, fora: true), Ideia('Ver um filme de que você gosta de novo', 180),
  Ideia('Sentar em uma praça e observar as árvores', 60, fora: true), Ideia('Passar a tarde fazendo o que der vontade', 180),
];

/// As que cabem no tempo, da mais longa para a mais curta. Nunca vazia.
List<Ideia> ideiasPara({required int minutos, required bool comAlguem, required bool fora}) {
  final l = [for (final i in ideias) if (i.comAlguem == comAlguem && i.fora == fora && i.minutos <= minutos) i];
  return [for (final t in const [180, 60, 15]) ...l.where((i) => i.minutos == t)];
}

/// A ideia curta do dia: muda sozinha todo dia e a cada "Ver outra ideia".
String ideiaDoDia(DateTime dia, int outra) {
  final l = [for (final i in ideias) if (i.minutos == 15) i.nome];
  return l[(DateTime.utc(dia.year, dia.month, dia.day).millisecondsSinceEpoch ~/ 86400000 + outra) % l.length];
}
