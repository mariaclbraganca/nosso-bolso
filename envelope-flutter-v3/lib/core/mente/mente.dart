/// Cuidando da mente, com o Rabbit. Apoio, nunca diagnóstico. Tudo aqui é só
/// da pessoa: não entra em relatório nem na soma da família.
library;


enum Acao {
  ar('Respirar comigo por 1 minuto', 'Eu mostro quando puxar e soltar o ar'),
  volta('Prestar atenção no que está em volta', 'Ajuda quando a cabeça não para'),
  tira('Tirar uma preocupação da cabeça', 'Você fala ou escreve, e eu guardo'),
  sono('Me preparar para dormir', 'Quatro passos simples, um de cada vez'),
  bom('Guardar uma coisa boa', 'Para reler quando quiser'),
  conversa('Falar com alguém', 'Ver quem você escolheu chamar'),
  leve('Deixar o meu dia mais leve', 'Fica só o que não pode esperar'),
  esperar('Deixar compra grande para amanhã', 'Amanhã eu pergunto se você ainda quer');

  const Acao(this.nome, this.texto);
  final String nome, texto;
}

enum Sente {
  bem('Estou bem', 'Que bom! Não precisa fazer nada. Se quiser, guarde uma coisa boa de hoje.', [Acao.bom]),
  cansaco('Com cansaço', 'Então hoje é dia de diminuir. Escolha uma destas coisas, ou nenhuma.', [Acao.leve, Acao.sono, Acao.ar]),
  tristeza('Com tristeza', 'Sinto muito que esteja assim. Você não precisa resolver tudo hoje.', [Acao.conversa, Acao.leve, Acao.ar]),
  ansiedade('Com ansiedade', 'Vamos fazer uma coisa só. Comece pela primeira, que leva um minuto.', [Acao.ar, Acao.volta, Acao.tira]),
  raiva('Com irritação', 'Tudo bem sentir isso. Se der, saia de perto do que irritou por alguns minutos.', [Acao.volta, Acao.ar, Acao.leve]),
  acelerado('Com a mente acelerada', 'Vamos mais devagar: decisão grande pode esperar até amanhã.', [Acao.esperar, Acao.tira, Acao.sono]),
  naosei('Não sei dizer', 'Não precisa saber o nome do que sente. Escolha o que parecer mais fácil.', [Acao.volta, Acao.ar, Acao.conversa]);

  const Sente(this.nome, this.fala, this.acoes);
  final String nome, fala;
  final List<Acao> acoes;
  static Sente? de(Object? s) => values.where((x) => x.name == s).firstOrNull;
}

const avisoAcelerado = 'Dormiu pouco e mesmo assim está com muita energia? Se isso não é comum para você, vale falar com seu médico hoje.';

/// Se o texto falar em morte ou em se machucar, a ajuda aparece antes de tudo.
final _perigo = RegExp(
    r'(me matar|me mato|me matasse|suic[ií]d|(quero|queria|vontade de|pensando em|melhor) (morrer|sumir)|n[ãa]o quero (mais )?viver|n[ãa]o aguento (mais )?viver|tirar (a )?minha (pr[óo]pria )?vida|acabar com (tudo|a minha vida|minha vida)|me machucar|me cortar|me ferir)',
    caseSensitive: false);
bool pedeAjuda(String texto) => _perigo.hasMatch(texto);

const emVolta = [
  ('5 coisas que você vê', 'Olhe em volta, devagar. Pode ser a porta, a sua mão, uma cor.'),
  ('4 coisas que você pode tocar', 'A roupa, a cadeira, a parede. Sinta se é macio, frio ou áspero.'),
  ('3 sons que você ouve', 'Pode ser longe ou perto. Um carro, um passarinho, a geladeira.'),
  ('2 cheiros', 'Se não sentir nenhum, pense em dois cheiros de que você gosta.'),
  ('1 gosto', 'O gosto que está na boca agora. Ou tome um gole de água.'),
];
const passosDoSono = [
  ('Diminua a luz', 'Apague a luz do teto. Um abajur já basta.', 'Já diminuí'),
  ('Tire uma preocupação da cabeça', 'Se algo não sai da cabeça, eu guardo até amanhã.', 'Não preciso, seguir'),
  ('Deixe o celular longe da cama', 'Coloque para carregar do outro lado do quarto. O alarme toca de lá.', 'Vou deixar longe'),
  ('Deite e solte o ar devagar', 'Puxe pelo nariz e solte bem devagar. Não precisa contar.', 'Boa noite'),
];
const coisasBoas = ['Ri de alguma coisa', 'Comi algo gostoso', 'Falei com quem eu gosto', 'Descansei', 'Consegui fazer uma coisa difícil', 'Ouvi uma música boa'];
const passosPequenos = ['Anotar a data', 'Mandar uma mensagem', 'Fazer uma ligação', 'Perguntar para alguém', 'Separar um papel ou objeto'];

typedef PerguntaCombinado = ({String chave, String titulo, List<String> opcoes});
const combinado = <PerguntaCombinado>[
  (chave: 'sinal', titulo: 'Como eu percebo que não estou bem?', opcoes: ['Durmo pouco', 'Durmo demais', 'Fico sem comer', 'Quero ficar só', 'Gasto mais que o normal', 'Falo muito rápido', 'Tudo me irrita']),
  (chave: 'ajuda', titulo: 'O que me ajuda?', opcoes: ['Silêncio', 'Música', 'Tomar banho', 'Sair um pouco', 'Ficar perto de alguém', 'Dormir mais cedo', 'Luz baixa']),
  (chave: 'evita', titulo: 'O que piora?', opcoes: ['Barulho', 'Muitas perguntas', 'Cobrança', 'Tela até tarde', 'Ficar sem comer', 'Tomar decisão grande']),
  (chave: 'chama', titulo: 'Quem eu quero chamar?', opcoes: ['Alguém de casa', 'Um amigo ou amiga', 'Meu médico', 'Meu psicólogo', 'CVV, no 188']),
];

/// Respiração de um minuto: 4 segundos puxando, 6 soltando.
const segundosDeAr = 60;
bool puxando(int s) => s % 10 < 4;

/// O horário do aviso de dormir, em minutos: das 19h à 1h, de meia em meia hora.
int mudarHoraDeDormir(int minutos, int muda) => (minutos + muda).clamp(19 * 60, 25 * 60);
String horaEscrita(int m) => '${(m ~/ 60) % 24}h${m % 60 == 0 ? '' : '${m % 60}'.padLeft(2, '0')}';

/// O que a pessoa marcou num dia. A última resposta é a que vale.
class DiaMente {
  DiaMente(this.data, Object? json) : _m = (json is Map ? json : const {});
  final DateTime data;
  final Map _m;
  Sente? get sente => Sente.de(_m['s']);

  /// true dormiu bem, false dormiu pouco, null não disse.
  bool? get dormiu => _m['dormiu'] as bool?;
  bool get vazio => sente == null && dormiu == null;
  bool get dificil => sente != null && sente != Sente.bem;
}

/// Quando muitos dias seguidos foram difíceis, o Rabbit conversa uma vez, com
/// calma. Depois fica um mês sem tocar no assunto.
bool conversarSobreOsDias(List<DiaMente> semana, DateTime hoje, DateTime? ultimaVez) {
  if (ultimaVez != null && hoje.difference(ultimaVez).inDays < 30) return false;
  final ditos = [for (final d in semana) if (d.sente != null) d], dificeis = ditos.where((d) => d.dificil).length;
  return dificeis >= 4 && dificeis >= ditos.length - 1 && ditos.last.dificil;
}

/// Uma pista, nunca uma conclusão: dias em que dormir pouco e um dia difícil
/// apareceram juntos. null quando não dá para dizer nada.
String? pistaDoSono(List<DiaMente> dias) {
  final pouco = [for (final d in dias) if (d.dormiu == false) d], juntos = pouco.where((d) => d.dificil).length;
  if (juntos < 2 || juntos * 2 < pouco.length + 1) return null;
  final bem = dias.where((d) => d.dormiu == true && d.dificil).length;
  if (bem >= juntos) return null;
  return juntos == pouco.length ? 'Nos $juntos dias em que dormiu pouco, você também marcou que não estava bem.' : 'Em $juntos dos ${pouco.length} dias em que dormiu pouco, você também marcou que não estava bem.';
}

/// "Silêncio e música": junta as respostas numa frase, sem mexer em sigla.
String emFrase(List<String> l) {
  final m = [
    for (final (i, x) in l.indexed) i == 0 || x.length < 2 || x[1] == x[1].toUpperCase() ? x : '${x[0].toLowerCase()}${x.substring(1)}',
  ];
  return m.length < 2 ? m.join() : '${m.take(m.length - 1).join(', ')} e ${m.last}';
}
