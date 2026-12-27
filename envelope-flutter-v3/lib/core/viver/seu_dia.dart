/// Seu dia: uma coisa por vez, do tamanho do dia da pessoa. No dia difícil
/// fica só o que não pode esperar. O que vence hoje nunca some.
library;

import '../plano/contas_lista.dart';

enum ModoDia {
  normal('Dia normal', 'Dou conta das coisas de sempre'),
  corrido('Dia corrido', 'Tenho pouco tempo hoje'),
  dificil('Dia difícil', 'Hoje está pesado');

  const ModoDia(this.nome, this.texto);
  final String nome, texto;
  static ModoDia? de(Object? s) => values.where((m) => m.name == s).firstOrNull;
}

enum Abre { receita, comida, alimentacao, contas, treino, ideia, nada }

class Tarefa {
  const Tarefa(this.chave, this.de, this.titulo, this.texto, this.porque, {this.icone = 'ok', this.botao = '', this.abre = Abre.nada, this.receita, this.conta, this.atrasada = false, this.feita = false});
  final String chave, de, titulo, texto, porque, icone, botao;
  final Abre abre;
  final String? receita;

  /// A conta de verdade: "Já paguei" abre o pagamento, nunca só marca.
  final Map<String, dynamic>? conta;
  final bool atrasada;

  /// O app já viu que foi feita: refeição registrada, treino terminado.
  final bool feita;
}

typedef ComidaDoDia = ({String qual, String? receita, int minutos, bool temTudo, bool feita});
typedef TreinoDoDia = ({String titulo, int minutos, int curto, int? diasDescanso, bool feito});
typedef Extra = ({String chave, String de, String titulo});

/// O que o app sabe agora. null = ainda não carregou (ou não se aplica).
class DadosDia {
  const DadosDia({required this.agora, this.comida, this.contas, this.treino, this.ideia = ''});
  final DateTime agora;
  final ComidaDoDia? comida;
  final List<Map<String, dynamic>>? contas;
  final TreinoDoDia? treino;
  final String ideia;
}

String chaveDaConta(Map<String, dynamic> c) => 'conta:${c['id'] ?? c['_id']}';

/// Em aberto e vencendo hoje ou antes, da mais antiga para a mais nova.
List<Map<String, dynamic>> contasDeHoje(List<Map<String, dynamic>> contas, DateTime hoje) => [
      for (final c in contas)
        if (c['pago'] != true && _situacao(c, hoje) != SituacaoConta.emDia) c,
    ]..sort((a, b) => diaDaConta(a).compareTo(diaDaConta(b)));

SituacaoConta _situacao(Map<String, dynamic> c, DateTime hoje) {
  final v = DateTime.tryParse('${c['vencimento'] ?? ''}');
  if (v == null) return situacaoDaConta(c, hoje);
  final d = DateTime(v.year, v.month, v.day).compareTo(DateTime(hoje.year, hoje.month, hoje.day));
  return d < 0 ? SituacaoConta.atrasada : d == 0 ? SituacaoConta.venceHoje : SituacaoConta.emDia;
}

const _verbo = {'Café da manhã': 'Tomar o café da manhã', 'Almoço': 'Fazer o almoço', 'Lanche': 'Fazer um lanche', 'Jantar': 'Fazer o jantar'};

Tarefa _comer(ModoDia m, DadosDia d) {
  final c = d.comida!, r = c.receita;
  final titulo = switch (m) { ModoDia.normal => _verbo[c.qual] ?? 'Comer', ModoDia.corrido => 'Fazer uma comida rápida', ModoDia.dificil => 'Comer alguma coisa simples' };
  final hora = '${d.agora.hour}h${d.agora.minute.toString().padLeft(2, '0')}';
  final porque = switch (m) {
    ModoDia.dificil => 'Comer ajuda o corpo a passar pelo dia. Pode ser simples.',
    ModoDia.corrido => 'É uma comida rápida com o que tem na sua casa.',
    _ => c.temTudo ? 'São $hora, e tudo isso já tem na sua casa.' : 'São $hora. É a próxima refeição do seu dia.',
  };
  return Tarefa('comida:${c.qual}', feita: c.feita, 'Alimentação', titulo, r == null ? 'A raposa ajuda a escolher.' : '$r. Pronto em ${c.minutos} minutos.', porque,
      icone: 'tigela', botao: r == null ? 'Escolher a comida' : m == ModoDia.dificil ? 'Ver como faz' : 'Abrir a receita', abre: r == null ? Abre.comida : Abre.receita, receita: r);
}

Tarefa _pagar(ModoDia m, Map<String, dynamic> c, int quantas, DateTime hoje) {
  final nome = '${c['nome'] ?? 'Conta'}'.trim(), atrasada = _situacao(c, hoje) == SituacaoConta.atrasada;
  final dia = diaDaConta(c), vence = atrasada ? 'Ela venceu no dia $dia.' : 'Ela vence hoje.';
  return Tarefa(chaveDaConta(c), 'Contas', 'Pagar a conta: $nome', m == ModoDia.dificil ? '$vence Outra pessoa da casa também pode pagar.' : vence,
      atrasada ? 'Ela já venceu. Quanto antes pagar, menor o juro.' : quantas > 1 ? 'São $quantas contas para hoje. Mostro uma por vez.' : 'É a única conta que vence hoje.',
      icone: 'etiqueta', botao: 'Ver todas as contas', abre: Abre.contas, conta: c, atrasada: atrasada);
}

Tarefa _treinar(ModoDia m, TreinoDoDia t) {
  final n = t.diasDescanso;
  return m == ModoDia.corrido
      ? Tarefa('treino', feita: t.feito, 'Exercícios', 'Mexer o corpo por ${t.curto} minutos', 'Uma versão curta, em casa.', 'O treino completo pode ficar para outro dia. Poucos minutos já soltam o corpo.', icone: 'passo', botao: 'Abrir o treino', abre: Abre.treino)
      : Tarefa('treino', feita: t.feito, 'Exercícios', 'Treinar ${t.minutos} minutos', '${t.titulo}. Em casa, com o app ensinando.',
          n == null || n < 1 ? 'Faz parte da sua semana.' : 'Seu último treino foi há ${n == 1 ? 'um dia' : '$n dias'}. O corpo já descansou.', icone: 'passo', botao: 'Abrir o treino', abre: Abre.treino);
}

/// As coisas de hoje, na ordem em que aparecem.
List<Tarefa> tarefasDoDia(ModoDia m, DadosDia d, {List<Extra> extras = const []}) {
  final contas = contasDeHoje(d.contas ?? const [], d.agora);
  return [
    if (d.comida != null) _comer(m, d),
    for (final c in contas) _pagar(m, c, contas.length, d.agora),
    for (final e in extras)
      if (m != ModoDia.dificil || e.de != 'Lazer') Tarefa(e.chave, e.de, e.titulo, 'Você escolheu colocar no seu dia.', 'Foi você quem pediu para lembrar disto.', icone: e.de == 'Lazer' ? 'coracao' : 'ok'),
    if (d.treino != null && m != ModoDia.dificil) _treinar(m, d.treino!),
    if (m == ModoDia.normal && d.ideia.isNotEmpty)
      Tarefa('lazer', 'Lazer', 'Fazer algo de que você gosta', 'Uma ideia: ${d.ideia[0].toLowerCase()}${d.ideia.substring(1)}.', 'Descansar também faz parte do dia. Não é prêmio por ter feito o resto.', icone: 'coracao', botao: 'Ver outra ideia', abre: Abre.ideia),
  ];
}

/// O que a pessoa guardou de hoje.
class MeuDia {
  MeuDia(Object? json) : _m = (json is Map ? json : const {}).cast<String, dynamic>();
  final Map<String, dynamic> _m;
  ModoDia? get modo => ModoDia.de(_m['modo']);
  List<String> _l(String k) => [for (final x in (_m[k] as List?) ?? const []) '$x'];
  late final feitos = _l('feitos'), adiados = _l('adiados');

  int get ideia => (_m['ideia'] as num?)?.toInt() ?? 0;
  List<Extra> get extras => [for (final e in (_m['extras'] as List?) ?? const []) (chave: '${(e as Map)['k']}', de: '${e['de']}', titulo: '${e['t']}')];

  Map<String, dynamic> com(Map<String, dynamic> muda) => {..._m, ...muda};
  static Map<String, dynamic> extra(Extra e) => {'k': e.chave, 'de': e.de, 't': e.titulo};

  List<Tarefa> restam(List<Tarefa> l) => [for (final t in l) if (!t.feita && !feitos.contains(t.chave) && !adiados.contains(t.chave)) t];
}

String falaDoDia(ModoDia m, {required bool comecou}) => comecou
    ? 'Muito bem. Agora, esta.'
    : switch (m) {
        ModoDia.normal => 'Uma coisa por vez. Comece por esta.',
        ModoDia.corrido => 'Escolhi só o que é rápido.',
        ModoDia.dificil => 'Hoje é só isto. O resto pode esperar, e está tudo bem.',
      };
