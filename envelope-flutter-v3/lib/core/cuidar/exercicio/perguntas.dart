/// A conversa de primeira vez, em cinco partes. As respostas são só da pessoa.
library;

const capitulos = ['Seu motivo', 'Seu dia', 'Seu corpo', 'Sua mente', 'Seu jeito'];

enum TipoPergunta { opcoes, corpo, mente, respira }

class PerguntaTreino {
  const PerguntaTreino(this.id, this.capitulo, this.titulo, this.apoio, this.opcoes, {this.sweet = false, this.maximo = 1, this.sozinhas = const [], this.tipo = TipoPergunta.opcoes});
  final String id, titulo, apoio;
  final int capitulo, maximo;

  /// chave: (texto, resposta do unicórnio).
  final Map<String, (String, String)> opcoes;

  /// Quem pergunta: Sweet ou Happy.
  final bool sweet;

  /// Marcar uma destas tira as outras.
  final List<String> sozinhas;
  final TipoPergunta tipo;

  String nome(String k) => opcoes[k]?.$1 ?? '';
}

const perguntasTreino = [
  PerguntaTreino('obj', 0, 'Por que se cuidar importa para você agora?', 'Escolha o motivo mais seu. Vou lembrar dele nos dias difíceis.', {
    'vida': ('Ter fôlego e energia para viver o dia', 'Fôlego para o que você gosta. Guardei.'),
    'dor': ('Acordar e me mexer sem dor', 'Vamos soltar e fortalecer, nessa ordem.'),
    'forca': ('Sentir meu corpo forte e capaz', 'Seu corpo vai te surpreender.'),
    'mente': ('Ter a cabeça mais leve', 'Mexer o corpo e respirar vão ser parte disso.'),
    'fam': ('Estar bem ao lado da minha família', 'Que motivo bonito. Vamos juntos.'),
  }, sweet: true),
  PerguntaTreino('sent', 1, 'Quanto tempo você passa sentado num dia comum?', 'Conte trabalho, carro, sofá e celular.', {
    '4': ('Menos de 4 horas', 'Você já fica bastante de pé. Ótimo.'),
    '6': ('De 4 a 8 horas', 'Dá para quebrar esse tempo com pausas curtinhas.'),
    '8': ('Mais de 8 horas', 'Então as pausas vão ser tão importantes quanto o treino.'),
  }),
  PerguntaTreino('mexe', 1, 'Em quantos dias da semana você se mexe a ponto de respirar mais rápido?', 'Vale caminhar depressa, subir escada, faxina pesada.', {
    '0': ('Nenhum', 'Tudo certo. Qualquer passo a partir daqui já é ganho.'),
    '1': ('1 ou 2 dias', 'Já existe uma base. Vamos em cima dela.'),
    '3': ('3 ou 4 dias', 'Muito bom. Você está mais perto do que pensa.'),
    '5': ('5 ou mais', 'Uau. Então nosso foco será força e equilíbrio.'),
  }),
  PerguntaTreino('forca', 1, 'E em quantos dias você faz força com o corpo?', 'Vale agachar, empurrar, carregar peso ou treinar.', {
    '0': ('Nenhum', 'É aqui que mais dá para ganhar. Meta: dois dias.'),
    '1': ('1 dia', 'Falta só mais um para o recomendado.'),
    '2': ('2 dias ou mais', 'Você já está no recomendado. Vamos cobrir o corpo todo.'),
  }),
  PerguntaTreino('saude', 2, 'Algum destes casos é o seu?', 'Aqui é só sobre o corpo. Sobre as emoções eu pergunto depois. Se tiver dúvida sobre uma dor no peito, marque. Ninguém da família vê.', {
    'peito': ('Dor ou aperto no peito', 'Anotado. Vou cuidar disso com você.'),
    'ar': ('Falta de ar sem motivo ou com pouco esforço', 'Anotado. Vou cuidar disso com você.'),
    'tont': ('Tontura forte, desmaio ou coração disparado', 'Anotado. Vou cuidar disso com você.'),
    'cor': ('Doença do coração', 'Anotado. Vou cuidar disso com você.'),
    'diab': ('Diabetes', 'Anotado. Vou cuidar disso com você.'),
    'rim': ('Doença dos rins', 'Anotado. Vou cuidar disso com você.'),
    'grav': ('Gravidez', 'Anotado. Vou cuidar disso com você.'),
    'cir': ('Cirurgia ou lesão recente', 'Anotado. Vou cuidar disso com você.'),
    'nenhum': ('Nenhum', 'Que bom. Se algo mudar, me conte.'),
    'pref': ('Prefiro não dizer', 'Tudo bem. Começo só com o mais leve.'),
  }, sweet: true, maximo: 9, sozinhas: ['nenhum', 'pref']),
  PerguntaTreino('dores', 2, 'Alguma parte do corpo dói?', 'Toque no desenho ou na lista. Se nada dói, é só continuar.', {}, sweet: true, tipo: TipoPergunta.corpo),
  PerguntaTreino('casa', 2, 'O que você tem por perto em casa?', 'Pode marcar mais de um.', {
    'chao': ('Só o chão e a parede', 'É o que basta para começar.'),
    'cad': ('Cadeira firme', 'Ela vai nos ajudar já na primeira descoberta.'),
    'ela': ('Elástico', 'Perfeito para as costas.'),
    'bar': ('Barra', 'Vamos chegar nela com calma.'),
  }, maximo: 9, sozinhas: ['chao']),
  PerguntaTreino('mente', 3, 'Como têm sido suas duas últimas semanas?', 'Só você vê. Não é um teste nem um diagnóstico.', {}, sweet: true, tipo: TipoPergunta.mente),
  PerguntaTreino('respira', 3, 'Respire comigo por 40 segundos', 'Quero descobrir se isso funciona para você.', {
    'sim': ('Senti diferença', 'Então a respiração entra no seu plano.'),
    'pouco': ('Um pouco', 'Vamos dar mais algumas chances a ela.'),
    'nao': ('Não senti', 'Sem problema. Seu relaxamento virá pelo movimento e pela yoga.'),
  }, sweet: true, tipo: TipoPergunta.respira),
  PerguntaTreino('quando', 4, 'Seu cuidado vem logo depois de quê?', 'Grudar num hábito que já existe ajuda a lembrar.', {
    'acordar': ('Acordar', 'Antes de o dia tomar conta.'),
    'trabalho': ('Chegar do trabalho', 'Uma ponte entre o trabalho e a casa.'),
    'banho': ('Antes do banho', 'Prático: treina e já toma banho.'),
    'dormir': ('Antes de dormir', 'Só coisas calmas nesse horário.'),
    'varia': ('Cada dia é um dia', 'Então o convite espera por você.'),
  }),
  PerguntaTreino('para', 4, 'O que mais costuma atrapalhar?', 'Vamos deixar a saída combinada desde já.', {
    'tempo': ('Falta de tempo', 'Combinado: se faltar tempo, faço caber em 3 minutos.'),
    'cansa': ('Cansaço', 'Combinado: se bater cansaço, começamos por uma prática leve.'),
    'animo': ('Falta de ânimo', 'Combinado: sem ânimo, faça só o primeiro movimento. Depois decide.'),
    'verg': ('Vergonha', 'Combinado: o treino é só seu. Ninguém fica sabendo dos detalhes.'),
    'chato': ('Acho chato', 'Combinado: se ficar chato, a gente troca na hora.'),
  }, sweet: true),
  PerguntaTreino('junto', 4, 'Quer dividir uma meta com alguém de casa?', 'A meta é igual para todos. Não tem ranking.', {
    'sim': ('Sim, uma meta juntos', 'Vocês somam os cuidados da semana.'),
    'um': ('Só no fim de semana', 'Um momento juntos, e o resto é seu.'),
    'nao': ('Prefiro sozinho', 'Respeitado. Dá para mudar quando quiser.'),
  }, sweet: true),
];

PerguntaTreino perguntaDe(String id) => perguntasTreino.firstWhere((p) => p.id == id);

/// Três perguntas próprias (não é escala clínica): 0 = melhor, 3 = pior.
const perguntasMente = [
  ('Tensão ou preocupação', ['Quase nunca', 'Alguns dias', 'Muitos dias', 'Todo dia']),
  ('Ânimo para as coisas', ['Todo dia', 'Muitos dias', 'Alguns dias', 'Quase nunca']),
  ('Sono que descansa', ['Todo dia', 'Muitos dias', 'Alguns dias', 'Quase nunca']),
];

/// Descoberta do corpo: (grupo, nome, movimento, instrução).
const testesDoCorpo = [
  ('pernas', 'Pernas', 'cadeira', 'Sente e levante no seu ritmo. Conte quantas vezes.'),
  ('empurrar', 'Peito e braços', 'parede', 'Aproxime o peito da parede e volte, sem pressa.'),
  ('abdomen', 'Centro do corpo', 'inseto', 'Braço e perna opostos descem juntos.'),
  ('costas', 'Costas', 'superh', 'Suba pouco, olhando para o chão.'),
  ('equilibrio', 'Equilíbrio', 'arvore', 'Fique num pé só. Uma parede por perto ajuda.'),
];

/// Marca ou desmarca, respeitando o limite e o "nenhum".
List<String> responder(PerguntaTreino p, List<String> antes, String v) {
  if (antes.contains(v)) return [for (final x in antes) if (x != v) x];
  if (p.sozinhas.contains(v)) return [v];
  final n = [for (final x in antes) if (!p.sozinhas.contains(x)) x, v];
  return n.length > p.maximo ? n.sublist(n.length - p.maximo) : n;
}
