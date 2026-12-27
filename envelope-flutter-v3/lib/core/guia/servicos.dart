/// O jeito "cada dia é diferente": serviços que aparecem na hora, vendas e aula.
library;

import 'rotina.dart';

const trabalhosDeServico = {'foto': 'Fotografia', 'fora': 'Serviço fora', 'venda': 'Vendas'};
const metaDeAcordar = 420;
const turnos = {'manha': ('De manhã', 540, 780), 'tarde': ('À tarde', 780, 1050), 'noite': ('À noite', 1080, 1380)};
const almocoDaCasa = {'todos': 'Todos os dias', 'semana': 'De segunda a sexta', 'nao': 'Não faço'};

/// {chave: (nome, passo pequeno)}. Só as escolhidas entram no dia.
const metasDoAno = <String, (String, String)>{
  'cliente': ('3 clientes por semana', 'Oferecer a 3 pessoas por dia de trabalho'),
  'nota': ('Notas excelentes', 'Rever a aula de ontem por 20 minutos'),
  'renda': ('A renda do mês que você quer', 'Anotar cada pagamento no mesmo dia'),
  'corpo': ('Corpo forte e saudável', 'Movimento todo dia e nenhuma refeição pulada'),
  'idioma': ('Outro idioma', '15 minutos por dia, sempre na mesma hora'),
  'musica': ('Tocar um instrumento', '15 minutos, 3 vezes por semana'),
  'viagem': ('Viagem internacional', 'Um valor por mês em Lazer e sonhos'),
};
const maximoDeMetas = 3;

const jeitosDeMexer = {'forca': ('Força', 'Para pôr a raiva para fora'), 'bike': ('Bicicleta', 'Para esvaziar a cabeça'), 'danca': ('Dança', 'Três músicas que você gosta'), 'luta': ('Artes marciais', 'Só o que você já sabe, no ar, sem contato')};

extension RotinaServicos on Rotina {
  bool get servicos => m['servicos'] == true;
  List<String> get trabalhos => [for (final k in trabalhosDeServico.keys) if (((m['trabalhos'] as List?) ?? const []).contains(k)) k];
  String get oQueVende => '${m['vende'] ?? ''}'.trim();
  Set<int> get diasDeAula => {for (final x in (m['aula_dias'] as List?) ?? const []) if (x is int) x};
  int get saiParaAula => (m['aula_sai'] as num?)?.toInt() ?? 1085;
  int get voltaDaAula => (m['aula_volta'] as num?)?.toInt() ?? 1305;
  bool get cachorros => m['cachorros'] == true;
  String get fazAlmoco => almocoDaCasa.containsKey(m['almoco']) ? m['almoco'] as String : 'nao';
  List<String> get metas => [for (final k in metasDoAno.keys) if (((m['metas_ano'] as List?) ?? const []).contains(k)) k];

  /// Clientes fechados na semana que começa nesta segunda.
  int clientesDaSemana(DateTime dia) => (m['clientes'] as Map?)?['semana'] == _segunda(dia) ? ((m['clientes'] as Map)['n'] as num).toInt() : 0;
  Map<String, dynamic> comClientes(DateTime dia, int n) => {'clientes': {'semana': _segunda(dia), 'n': n < 0 ? 0 : n}};

  String get passoDaMeta {
    final k = metas.where(const {'idioma', 'musica', 'nota'}.contains).firstOrNull;
    return k == null ? 'Quinze minutos em algo que você quer aprender.' : '${metasDoAno[k]!.$2}.';
  }

  /// A escolha do dia vale mais que o costume.
  bool temAula(DateTime dia, DiaGuia d) => d.m['aula'] is bool ? d.m['aula'] as bool : diasDeAula.contains(dia.weekday);
  bool cozinha(DateTime dia, DiaGuia d) => d.m['alm'] is bool
      ? d.m['alm'] as bool
      : switch (fazAlmoco) { 'todos' => true, 'semana' => dia.weekday <= DateTime.friday, _ => false };
}

String _segunda(DateTime d) => DateTime(d.year, d.month, d.day - d.weekday + 1).toIso8601String().substring(0, 10);

extension DiaServicos on DiaGuia {
  /// '', livre, foto, fora ou venda.
  String get servico => const {'livre', 'foto', 'fora', 'venda'}.contains(m['servico']) ? m['servico'] as String : '';
  bool get saiDeCasa => servico == 'foto' || servico == 'fora';
  int get comeca => (m['ini'] as num?)?.toInt() ?? 780;
  int get termina => (m['ate'] as num?)?.toInt() ?? 1050;
  String get jeito => jeitosDeMexer.containsKey(m['ex']) ? m['ex'] as String : 'forca';
  String get so5 => '${m['so5'] ?? ''}';
  bool get dormiuTarde => m['dormi_tarde'] == true;

  /// Trocar o dia não apaga o que já foi feito.
  DiaGuia comServico(String k, {int? ini, int? ate}) => DiaGuia({...m, 'servico': k, if (ini != null) 'ini': ini, if (ate != null) 'ate': ate});
}

/// O serviço e a aula caem na mesma hora: a pessoa decide, o guia só avisa.
bool aulaNoMesmoHorario(Rotina r, DateTime dia, DiaGuia d) =>
    d.saiDeCasa && r.temAula(dia, d) && d.comeca < r.voltaDaAula && d.termina > r.saiParaAula - 20;
bool vaiParaAula(Rotina r, DateTime dia, DiaGuia d) => r.temAula(dia, d) && !aulaNoMesmoHorario(r, dia, d);

/// Está fora entre 10h e 11h40, quando faria o almoço da casa.
bool foraNaHoraDeCozinhar(DiaGuia d) => d.saiDeCasa && d.comeca - 40 < 700 && d.termina + 20 > 600;
