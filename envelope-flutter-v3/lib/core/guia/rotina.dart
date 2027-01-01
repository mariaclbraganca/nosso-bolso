/// O que a pessoa contou sobre o dia dela, e o que ela já marcou hoje.
library;

/// Horários em minutos desde a meia-noite. Passar de 1440 é depois da meia-noite.
const horasIniciais = {'acorda': 450, 'sai': 480, 'volta': 780, 'chega': 1050, 'deita': 1410};
const nomeDaHora = {'acorda': 'Acordo', 'sai': 'Saio de casa', 'volta': 'Volto do almoço', 'chega': 'Chego em casa', 'deita': 'Vou dormir'};
const metaDeDormir = 1410, passoDoSono = 15;

/// "7h30", "18h".
String horaDita(int m) {
  final t = m % 1440, r = t % 60;
  return '${t ~/ 60}h${r == 0 ? '' : r.toString().padLeft(2, '0')}';
}

/// "50 minutos", "4 horas", "3 horas e 40".
String duracaoDita(int m) => m < 90 ? '$m minutos' : '${m ~/ 60} ${m < 120 ? 'hora' : 'horas'}${m % 60 == 0 ? '' : ' e ${m % 60}'}';

/// O dia do guia vira às 4h: meia-noite e pouco ainda é a noite de hoje.
DateTime diaDoGuia(DateTime agora) => DateTime(agora.year, agora.month, agora.day - (agora.hour < 4 ? 1 : 0));
int minutoDoGuia(DateTime agora) => agora.hour * 60 + agora.minute + (agora.hour < 4 ? 1440 : 0);

class Rotina {
  const Rotina(this.m);
  final Map<String, dynamic> m;
  bool get pronta => m['pronta'] == true;

  /// Trabalha fora de casa e volta para almoçar.
  bool get fora => m['fora'] != false && m['servicos'] != true;
  int hora(String k) => ((m['horas'] as Map?)?[k] as num?)?.toInt() ?? horasIniciais[k]!;
  List<String> get ordem => fora ? const ['acorda', 'sai', 'volta', 'chega', 'deita'] : const ['acorda', 'deita'];

  /// Troca um horário; null quando ele encosta no vizinho.
  Map<String, int>? comHora(String k, int v) {
    final x = k == 'deita' && v < 300 ? v + 1440 : v, i = ordem.indexOf(k);
    if (i > 0 && x < hora(ordem[i - 1]) + (k == 'sai' ? 15 : 60)) return null;
    if (i < ordem.length - 1 && x > hora(ordem[i + 1]) - (k == 'acorda' ? 15 : 60)) return null;
    return {for (final o in horasIniciais.keys) o: o == k ? x : hora(o)};
  }

  int get horasNaSemana => ((m['sem'] as num?)?.toInt() ?? 0).clamp(0, 3);
  int get horasNoSabado => ((m['sab'] as num?)?.toInt() ?? 0).clamp(0, 3);
  List<String> get materias => [for (final x in (m['materias'] as List?) ?? const []) if (estudos.containsKey(x)) '$x'];
  String get curso => '${m['curso'] ?? ''}'.trim();
  String ondeParou(String k) => '${(m['onde'] as Map?)?[k] ?? ''}'.trim();
  Set<String> get passosDoMestrado => {for (final x in (m['mestrado'] as List?) ?? const []) '$x'};
  List<({String quando, String nome, String texto})> get datas => [
        for (final x in (m['datas'] as List?) ?? const []) (quando: '${(x as Map)['quando']}', nome: '${x['nome']}', texto: '${x['texto'] ?? ''}'),
      ];

  bool get bicicletaNoSabado => m['bike_sab'] == true;
  /// Guardar um tempo para os afazeres do dia; quem montou o guia já começa com isto.
  bool get afazeresNoGuia => pronta && m['afazeres'] != false;

  /// A pergunta sobre amanhã vem no último passo da noite: um aviso só.
  bool get vesperaNoGuia => afazeresNoGuia && avisa && !desligados.contains('noite');
  bool get avisa => pronta && m['avisos'] != false;
  Set<String> get desligados => {for (final x in (m['off'] as List?) ?? const []) '$x'};
  int get agua => const [60, 90, 120].contains(m['agua']) ? m['agua'] as int : 90;
}

/// O que a pessoa marcou hoje.
class DiaGuia {
  const DiaGuia([this.m = const {}]);
  final Map<String, dynamic> m;
  Map<String, dynamic> _mapa(String k) => ((m[k] as Map?) ?? const {}).cast<String, dynamic>();
  Map<String, dynamic> get fim => _mapa('fim');
  bool acabou(String k) => fim.containsKey(k);
  int atraso(String k) => (_mapa('atraso')[k] as num?)?.toInt() ?? 0;
  int troca(String k) => (_mapa('troca')[k] as num?)?.toInt() ?? 0;
  bool get leve => m['leve'] == true;
  bool get bike => m['bike'] == true;
  String get como => '${m['como'] ?? ''}';

  /// '', 'pronto' ou 'eu'.
  String get jantar => '${m['jantar'] ?? ''}';

  DiaGuia _com(String k, Object? v) => DiaGuia({...m, k: v});
  DiaGuia terminar(String k, String como) => _com('fim', {...fim, k: como});
  DiaGuia voltar(String k) => _com('fim', {...fim}..remove(k));
  DiaGuia atrasar(String k, int min) => _com('atraso', {..._mapa('atraso'), k: atraso(k) + min});
  DiaGuia trocar(String k, int n) => _com('troca', {..._mapa('troca'), k: troca(k) + n});
  DiaGuia mudar(String k, Object? v) => _com(k, v);
}

/// {chave: (nome, frase, passos do bloco de 50 minutos)}.
const estudos = <String, (String, String, List<(int, String)>)>{
  'ing': ('Inglês', 'Todo dia um pouco vale mais do que muito num dia só.', [(10, 'Lembre as palavras de ontem, sem olhar'), (25, 'Uma aula ou um vídeo curto'), (15, 'Fale em voz alta o que aprendeu')]),
  'cur': ('Curso', 'Só a próxima aula. O resto espera.', [(5, 'Conte para você o que lembra da última aula'), (35, 'Assista à próxima, anotando pouco'), (10, 'Feche tudo e escreva 3 ideias')]),
  'mes': ('Mestrado', 'Um passo de cada vez até a inscrição.', [(5, 'Veja o próximo passo do caminho'), (35, 'Faça só esse passo, ou leia sobre o seu tema'), (10, 'Escreva o que descobriu')]),
};

/// As matérias de um dia. A primeira escolhida vem todo dia; as outras revezam
/// quando não cabem todas.
List<String> materiasDoDia(Rotina r, DateTime dia, {bool leve = false}) {
  final n = dia.weekday == DateTime.sunday ? 0 : dia.weekday == DateTime.saturday ? r.horasNoSabado : r.horasNaSemana, l = r.materias;
  if (n == 0 || l.isEmpty) return const [];
  if (leve || n == 1 || l.length == 1) return [l.first];
  if (n >= l.length) return l;
  return [l.first, l[1 + dia.weekday % (l.length - 1)]];
}

/// Os passos até a inscrição, na ordem. Os primeiros não dependem do edital.
const caminhoDoMestrado = [
  ('hist', 'Pedir o histórico da faculdade', 'Com carimbo e assinatura, ou com código de verificação. Costuma demorar: comece por ele.'),
  ('docs', 'Separar os documentos', 'Diploma frente e verso, RG, CPF e comprovante de endereço recente. A CNH pode não servir.'),
  ('latt', 'Atualizar o currículo Lattes', 'É grátis. Costuma valer pontos na seleção.'),
  ('prova', 'Juntar os comprovantes do Lattes', 'Especialização, pesquisa, monitoria, aulas e artigos. Sem comprovante, não vale ponto.'),
  ('edital', 'Ler o edital novo', 'As regras e as datas certas estão nele.'),
  ('disc', 'Escolher as matérias', 'Veja se o horário das aulas cabe no seu trabalho.'),
  ('taxa', 'Gerar e pagar a taxa', 'Ela costuma vencer antes do fim da inscrição.'),
  ('insc', 'Fazer a inscrição', 'Confira todos os arquivos antes de enviar.'),
];
