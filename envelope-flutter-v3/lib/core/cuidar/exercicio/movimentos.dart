/// Os movimentos do módulo Exercícios e as partes do corpo que cada um usa.
library;

/// Nome e lugar no desenho do corpo (150 x 285, de costas).
const regioes = <String, (String, double, double)>{
  'pescoco': ('Pescoço', 75, 46), 'ombros': ('Ombros', 46, 66), 'costas': ('Costas', 75, 88), 'lombar': ('Lombar', 75, 120),
  'punhos': ('Punhos', 26, 150), 'quadril': ('Quadril', 58, 146), 'joelhos': ('Joelhos', 60, 205), 'pes': ('Tornozelos', 62, 262),
};

String regiao(String k) => regioes[k]?.$1.toLowerCase() ?? '';

class Movimento {
  const Movimento(this.nome, this.figuras, this.dica, {this.reps, this.segundos, this.facil, this.forca = const [], this.cadeira = false, this.lados = false, this.cabecaBaixa = false});
  final String nome, dica;
  final List<String> figuras;
  final int? reps, segundos;

  /// Versão mais fácil (só na yoga).
  final String? facil;

  /// Partes que o movimento pode incomodar: some do treino de quem sente dor ali.
  final List<String> forca;

  /// Precisa de cadeira firme; faz um lado de cada vez; cabeça abaixo do coração.
  final bool cadeira, lados, cabecaBaixa;
}

const movimentos = <String, Movimento>{
  'cadeira': Movimento('Sentar e levantar', ['box-squat-start', 'box-squat-peak'], 'Encoste de leve na cadeira e suba empurrando o chão.', reps: 8, forca: ['joelhos'], cadeira: true),
  'agacha': Movimento('Agachamento', ['bodyweight-squat-start', 'bodyweight-squat-peak'], 'Desça só até onde for confortável. Calcanhar no chão.', reps: 8, forca: ['joelhos', 'quadril']),
  'parede': Movimento('Flexão na parede', ['wall-push-ups-start', 'wall-push-ups-peak'], 'Corpo reto. Aproxime o peito da parede e volte.', reps: 8, forca: ['punhos', 'ombros']),
  'inclina': Movimento('Flexão inclinada', ['incline-push-ups-start', 'incline-push-ups-peak'], 'Mãos num apoio firme, encostado na parede.', reps: 8, forca: ['punhos', 'ombros'], cadeira: true),
  'ponte': Movimento('Ponte', ['glute-bridge-start', 'glute-bridge-peak'], 'Empurre o chão com os pés e suba o quadril.', reps: 10, forca: ['pescoco']),
  'inseto': Movimento('Inseto morto', ['dead-bug-start', 'dead-bug-peak'], 'Braço e perna opostos descem juntos. Lombar no chão.', reps: 8),
  'prancha': Movimento('Prancha', ['high-plank-main'], 'Corpo em linha reta. Respire normalmente.', segundos: 20, forca: ['punhos', 'ombros', 'lombar']),
  'superh': Movimento('Elevação de costas', ['superman-start', 'superman-peak'], 'Suba pouco, olhando para o chão.', reps: 8, forca: ['lombar', 'pescoco', 'ombros']),
  'perdig': Movimento('Braço e perna opostos', ['bird-dog-start', 'bird-dog-peak'], 'Estique devagar, sem girar o quadril.', reps: 8, forca: ['punhos', 'joelhos']),
  'gato': Movimento('Mobilidade da coluna', ['cat-cow-main'], 'Arredonde as costas e depois abra o peito, sem pressa.', segundos: 30, facil: 'Faça sentado, com as mãos nos joelhos.', forca: ['punhos', 'joelhos']),
  'crianca': Movimento('Postura da criança', ['childs-pose-main'], 'Sente nos calcanhares e solte a testa no chão.', segundos: 40, facil: 'Coloque um travesseiro embaixo da testa.', forca: ['joelhos']),
  'agulha': Movimento('Fio na agulha', ['thread-the-needle-main'], 'Passe um braço por baixo do corpo e solte o ombro.', segundos: 30, facil: 'Fique na postura da criança.', forca: ['joelhos', 'ombros', 'pescoco'], lados: true),
  'joelho': Movimento('Joelho ao peito', ['knee-to-chest-stretch-main'], 'Abrace um joelho. A outra perna descansa.', segundos: 30, facil: 'Segure atrás da coxa.', lados: true),
  'cobra': Movimento('Cobra', ['cobra-stretch-main'], 'Peito aberto, ombros longe das orelhas.', segundos: 25, facil: 'Apoie os antebraços e suba menos.', forca: ['punhos', 'lombar']),
  'cachorro': Movimento('Cachorro olhando para baixo', ['downward-dog-main'], 'Quadril para o alto. Os joelhos podem dobrar.', segundos: 25, facil: 'Faça com as mãos na parede.', forca: ['punhos', 'ombros'], cabecaBaixa: true),
  'arvore': Movimento('Árvore', ['tree-pose-main'], 'Pé na panturrilha ou na coxa, nunca no joelho.', segundos: 25, facil: 'Encoste uma mão na parede.', forca: ['pes', 'joelhos'], lados: true),
  'borbol': Movimento('Borboleta deitada', ['reclined-butterfly-main'], 'Solas dos pés juntas. Deixe os joelhos caírem.', segundos: 45, facil: 'Travesseiros embaixo dos joelhos.', forca: ['quadril']),
  'frente': Movimento('Sentado, para a frente', ['seated-forward-fold-main'], 'Dobre os joelhos o quanto precisar.', segundos: 40, facil: 'Sente sobre uma almofada.', forca: ['lombar']),
  'paredep': Movimento('Pernas para o alto', ['legs-up-the-wall-main'], 'Pernas apoiadas na parede. Braços soltos.', segundos: 60, facil: 'Apoie as pernas numa cadeira.'),
  'relaxa': Movimento('Relaxamento', ['savasana-main'], 'Nada para fazer agora. Só respirar.', segundos: 45),
  'completa': Movimento('Flexão completa', ['push-up-peak', 'push-up-start'], 'Corpo reto do começo ao fim.', reps: 6, forca: ['punhos', 'ombros']),};

/// As seis trilhas; null = passo que ainda não tem aula nem entra no treino.
const trilhas = <({String chave, String nome, String texto, List<String?> movs, List<String> passos})>[
  (chave: 'empurrar', nome: 'Empurrar', texto: 'peito, ombros e braços', movs: ['parede', 'inclina', null, 'completa'], passos: ['Na parede', 'Inclinada', 'Joelho no chão', 'Completa']),
  (chave: 'pernas', nome: 'Pernas', texto: 'coxas e glúteos', movs: ['cadeira', 'agacha', null, null], passos: ['Sentar e levantar', 'Agachamento', 'Avanço', 'Búlgaro']),
  (chave: 'quadril', nome: 'Quadril', texto: 'glúteos e lombar', movs: ['ponte', null, null, null], passos: ['Ponte', 'Ponte pausada', 'Uma perna', 'Em pé, uma perna']),
  (chave: 'abdomen', nome: 'Abdômen', texto: 'centro do corpo', movs: ['inseto', null, 'prancha', null], passos: ['Inseto morto', 'Prancha no joelho', 'Prancha', 'Com toque']),
  (chave: 'costas', nome: 'Puxar', texto: 'costas', movs: ['superh', null, null, null], passos: ['Elevação de costas', 'Remada no elástico', 'Remada inclinada', 'Barra com apoio']),
  (chave: 'equilibrio', nome: 'Equilíbrio', texto: 'tornozelos e postura', movs: [null, null, 'arvore', null], passos: ['Um pé, com apoio', 'Um pé só', 'Árvore', 'Guerreiro III']),
];

const roteirosYoga = <String, (String, List<String>)>{
  'acordar': ('Yoga para acordar o corpo', ['gato', 'crianca', 'cachorro', 'cobra', 'arvore']),
  'costas': ('Yoga para costas e ombros', ['gato', 'agulha', 'crianca', 'joelho', 'relaxa']),
  'quadril': ('Yoga para soltar o quadril', ['joelho', 'borbol', 'crianca', 'frente', 'relaxa']),
  'noite': ('Yoga para relaxar', ['frente', 'borbol', 'joelho', 'paredep', 'relaxa']),
};

/// O caminho de cada grupo no treino de força, do mais leve ao mais forte.
const passosDoGrupo = <String, List<String>>{
  'pernas': ['cadeira', 'agacha'], 'empurrar': ['parede', 'inclina', 'completa'], 'costas': ['superh'], 'abdomen': ['inseto', 'prancha'], 'quadril': ['ponte'],
};
const nomeDoGrupo = {'pernas': 'Pernas', 'empurrar': 'Peito e braços', 'costas': 'Costas', 'abdomen': 'Centro do corpo', 'quadril': 'Glúteos'};

String grupoDe(String mov) =>
    mov == 'perdig' ? 'costas' : passosDoGrupo.entries.where((e) => e.value.contains(mov)).map((e) => e.key).firstOrNull ?? '';
