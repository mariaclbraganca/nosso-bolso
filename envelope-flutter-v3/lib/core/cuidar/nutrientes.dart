/// As 13 vitaminas e os 14 minerais: o que fazem, onde estão e quando sobram.
/// Função, comida e excesso conferidos no MedlinePlus e no Linus Pauling
/// Institute (Universidade de Oregon). Não indica suplemento nem dose.
library;

/// O que o exame de sangue consegue dizer.
enum NoExame {
  ajuda('Existe um exame que ajuda. Vale pedir quando há sintoma, risco de falta ou um resultado baixo antes.'),
  poucoDiz('Existe exame, mas ele diz pouco sobre o que você come. O médico pede por outros motivos.'),
  raro('Quase nunca se pede. Só quando o médico suspeita de algo.');

  const NoExame(this.texto);
  final String texto;
}

class Nutriente {
  const Nutriente(this.nome, this.faz, this.comidas, this.exame, {this.fora = '', this.demais = '', this.marcador, this.vitamina = false, this.lembrar = true});
  final String nome, faz;

  /// Alimentos da despensa e do prato que são boa fonte.
  final List<String> comidas;

  /// Fontes que o app não controla em casa.
  final String fora, demais;
  final NoExame exame;

  /// O exame do app que mede este nutriente.
  final String? marcador;
  final bool vitamina;

  /// Entra no "apareceu pouco"? Sal sobra, flúor vem da água, e outros não têm prova.
  final bool lembrar;
}

const _acumula = 'Fica guardada no corpo. Suplemento em excesso faz mal.';

/// Na ordem em que aparecem na tela. As chaves servem para o prato e a semana.
const nutrientes = <String, Nutriente>{
  'a': Nutriente('Vitamina A', 'Cuida da visão, da pele e dos ossos.', ['ovos', 'cenoura', 'abobora', 'couve', 'manga', 'mamao'], NoExame.raro, fora: 'fígado', demais: _acumula, vitamina: true),
  'b1': Nutriente('Vitamina B1', 'Transforma a comida em energia. Cuida do coração e dos nervos.', ['feijao', 'lentilha', 'carne', 'ovos'], NoExame.raro, fora: 'castanhas e sementes', vitamina: true),
  'b2': Nutriente('Vitamina B2', 'Ajuda no crescimento e na formação do sangue.', ['ovos', 'carne', 'leite', 'iogurte'], NoExame.raro, vitamina: true),
  'b3': Nutriente('Vitamina B3', 'Mantém a pele e os nervos saudáveis.', ['frango', 'peixe', 'carne', 'ovos', 'batata', 'abacate', 'feijao'], NoExame.raro, fora: 'amendoim', vitamina: true),
  'b5': Nutriente('Vitamina B5', 'Ajuda a usar a comida e a fazer hormônios.', ['ovos', 'frango', 'batata', 'abacate', 'brocolis', 'feijao'], NoExame.raro, vitamina: true),
  'b6': Nutriente('Vitamina B6', 'Cuida do cérebro e ajuda a formar o sangue.', ['banana', 'frango', 'carne', 'feijao', 'abacate'], NoExame.raro, demais: 'Suplemento em dose alta, por muito tempo, pode machucar os nervos.', vitamina: true),
  'b7': Nutriente('Vitamina B7', 'Ajuda a usar as proteínas e os carboidratos.', ['ovos', 'feijao', 'carne'], NoExame.raro, fora: 'castanhas', vitamina: true),
  'b9': Nutriente('Vitamina B9 (ácido fólico)', 'Forma o sangue e o DNA, junto com a B12.', ['feijao', 'lentilha', 'couve', 'brocolis', 'beterraba', 'laranja', 'alface', 'salada'], NoExame.ajuda, marcador: 'fola', vitamina: true),
  'b12': Nutriente('Vitamina B12', 'Cuida dos nervos e do sangue.', ['carne', 'peixe', 'ovos', 'frango', 'leite', 'iogurte'], NoExame.ajuda, marcador: 'b12', vitamina: true),
  'c': Nutriente('Vitamina C', 'Ajuda a cicatrizar e a aproveitar o ferro da comida.', ['laranja', 'goiaba', 'acerola', 'morango', 'kiwi', 'tangerina', 'mamao', 'tomate', 'brocolis', 'couve', 'repolho', 'couve-flor'], NoExame.raro, demais: 'Suplemento em dose alta pode dar pedra nos rins.', vitamina: true),
  'd': Nutriente('Vitamina D', 'Ajuda o corpo a usar o cálcio.', ['peixe', 'ovos'], NoExame.ajuda, fora: 'sol, com cuidado', demais: _acumula, marcador: 'vitd', vitamina: true, lembrar: false),
  'e': Nutriente('Vitamina E', 'Protege as células.', ['abacate', 'manga', 'mamao', 'couve', 'brocolis'], NoExame.raro, fora: 'castanhas, sementes e óleos', demais: _acumula, vitamina: true),
  'k': Nutriente('Vitamina K', 'Ajuda o sangue a coagular.', ['couve', 'brocolis', 'alface', 'repolho', 'couve-flor', 'salada'], NoExame.raro, demais: 'Quem toma anticoagulante mantém a quantidade de sempre e fala com o médico.', vitamina: true),
  'calcio': Nutriente('Cálcio', 'Forma ossos e dentes e move os músculos.', ['leite', 'iogurte', 'queijo', 'couve', 'brocolis', 'feijao'], NoExame.poucoDiz, fora: 'leite sem lactose e bebida vegetal com cálcio', demais: 'Suplemento em dose alta pode dar pedra nos rins.', marcador: 'calc'),
  'magnesio': Nutriente('Magnésio', 'Participa de centenas de reações, como as da energia.', ['feijao', 'lentilha', 'couve', 'aveia'], NoExame.poucoDiz, fora: 'castanhas e sementes', demais: 'O excesso vem do suplemento, não da comida. Cuidado com problema nos rins.', marcador: 'magn'),
  'potassio': Nutriente('Potássio', 'Faz nervos e músculos funcionarem.', ['banana', 'batata', 'batata-doce', 'laranja', 'tomate', 'abacate', 'abobora', 'feijao'], NoExame.poucoDiz, demais: 'Quem tem problema nos rins precisa falar com o médico.', marcador: 'pota'),
  'sodio': Nutriente('Sódio (sal)', 'Controla a água do corpo e a pressão.', [], NoExame.poucoDiz, fora: 'sal e comida pronta', demais: 'É o que mais sobra. Em excesso, sobe a pressão.', lembrar: false),
  'fosforo': Nutriente('Fósforo', 'Forma os ossos e guarda energia.', ['carne', 'peixe', 'frango', 'leite', 'iogurte'], NoExame.poucoDiz, demais: 'Refrigerante de cola e comida industrializada têm fósforo a mais.'),
  'ferro': Nutriente('Ferro', 'Leva o oxigênio pelo corpo.', ['carne', 'frango', 'peixe', 'feijao', 'lentilha'], NoExame.ajuda, demais: 'Sobrando, faz mal. Suplemento de ferro, só com exame e médico.', marcador: 'ferr'),
  'zinco': Nutriente('Zinco', 'Faz muitas partes do corpo funcionarem.', ['carne', 'ovos', 'peixe', 'feijao'], NoExame.poucoDiz, fora: 'frutos do mar', demais: 'Suplemento em dose alta, por semanas, faz faltar cobre.'),
  'cobre': Nutriente('Cobre', 'Ajuda a usar o ferro e a fazer energia.', ['aveia', 'feijao', 'lentilha'], NoExame.raro, fora: 'castanhas, sementes e fígado', lembrar: false),
  'selenio': Nutriente('Selênio', 'Protege as células e cuida da tireoide.', ['peixe', 'frango'], NoExame.raro, fora: 'castanha-do-pará, poucas por dia', demais: 'Em dose alta é tóxico, e a castanha-do-pará tem muito.', lembrar: false),
  'iodo': Nutriente('Iodo', 'Faz a tireoide funcionar.', ['peixe', 'ovos', 'leite'], NoExame.poucoDiz, fora: 'sal iodado, sem exagero', demais: 'Demais também atrapalha a tireoide.', lembrar: false),
  'manganes': Nutriente('Manganês', 'Ajuda a proteger as células.', ['feijao', 'aveia', 'couve'], NoExame.raro, fora: 'castanhas e chá', lembrar: false),
  'molibdenio': Nutriente('Molibdênio', 'Ajuda quatro enzimas do corpo.', ['feijao', 'lentilha'], NoExame.raro, lembrar: false),
  'fluor': Nutriente('Flúor', 'Deixa os dentes mais fortes.', [], NoExame.raro, fora: 'água tratada', demais: 'Demais mancha os dentes.', lembrar: false),
  'cromo': Nutriente('Cromo', 'Talvez ajude a insulina. Ainda há dúvida se o corpo precisa dele.', ['brocolis', 'aveia'], NoExame.raro, lembrar: false),
};
