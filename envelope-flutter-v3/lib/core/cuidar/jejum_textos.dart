/// Leituras, dicas e perguntas do Jejum. Linguagem simples e sem promessa.
library;

const leiturasJejum = <({String icone, String titulo, String texto, String mais})>[
  (icone: 'prato', titulo: 'Como sair do jejum', texto: 'Comece por algo leve: fruta, ovo, iogurte, sopa. Espere uns minutos e siga com uma refeição de verdade.', mais: 'Não precisa compensar o tempo sem comer. Coma até ficar bem.'),
  (icone: 'copo', titulo: 'O que posso beber?', texto: 'Água à vontade. Café e chá sem açúcar também entram.', mais: 'Suco, leite, refrigerante e álcool têm energia e encerram o jejum.'),
  (icone: 'lua', titulo: 'Dormir conta', texto: 'As horas de sono entram no jejum. Quem janta às 20h e toma café às 8h já fez 12 horas.', mais: 'Por isso o jeito mais fácil de começar é só parar de beliscar à noite.'),
  (icone: 'chama', titulo: 'Jejum e treino', texto: 'Em jejum longo, o treino do dia fica leve. No dia de força, coma antes ou logo depois.', mais: 'Tontura no treino é sinal para parar e comer.'),
  (icone: 'balanca', titulo: 'Jejum emagrece?', texto: 'Nos estudos, o resultado costuma ser parecido com o de comer um pouco menos no dia a dia.', mais: 'Serve para quem acha mais fácil ter horário do que contar comida. Não é obrigação para ninguém.'),
  (icone: 'sino', titulo: 'Quem não deve fazer', texto: 'Gestação, amamentação, menos de 18 anos, diabetes com remédio e histórico de transtorno alimentar: só com orientação médica.', mais: 'Se passar mal, encerre e coma. Desmaio, confusão ou dor no peito: ligue 192.'),
];

const dicasJejum = [
  ('Posso pôr limão na água?', 'Pode. Umas gotas quase não têm energia e dão gosto.'),
  ('Bateu fome agora?', 'Ela costuma vir em ondas. Beba água e espere uns 15 minutos. Continuou? Pode comer.'),
  ('Dor de cabeça?', 'Pode ser falta de água ou de café. Se não passar, encerre e coma.'),
];

const perguntasFome = [
  'A vontade começou de repente?',
  'Só um alimento específico resolveria?',
  'Você está cansado, ansioso ou entediado?',
];

/// Casos que pedem conversa com o médico antes do jejum. A resposta é única:
/// vale também para Exercícios e Alimentação, e ninguém da família vê.
const casosDeSaude = <String, String>{
  'peito': 'Dor ou aperto no peito',
  'ar': 'Falta de ar sem motivo ou com pouco esforço',
  'tont': 'Tontura forte, desmaio ou coração disparado',
  'cor': 'Doença do coração',
  'diab': 'Diabetes',
  'rim': 'Doença dos rins',
  'grav': 'Gravidez ou amamentação',
  'cir': 'Cirurgia ou lesão recente',
  'comer': 'Já tive problema com comida ou transtorno alimentar',
  'menor': 'Tenho menos de 18 anos',
};

/// Quem respondeu um destes casos e não foi liberado pelo médico não jejua aqui.
bool jejumFechado(Iterable<dynamic> saude, {required bool medicoLiberou}) =>
    !medicoLiberou && saude.any(casosDeSaude.containsKey);
