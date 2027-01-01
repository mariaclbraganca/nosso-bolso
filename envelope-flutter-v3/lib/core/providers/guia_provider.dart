import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../cuidar/alimentos.dart';
import '../cuidar/cardapio.dart';
import '../cuidar/horarios.dart' show horaTexto;
import '../cuidar/plano_alimentar/em_casa.dart';
import '../cuidar/plano_alimentar/montar.dart';
import '../cuidar/plano_alimentar/trocas.dart' show trocas;
import '../guia/encaixe_afazeres.dart';
import '../guia/passos_guia.dart';
import '../guia/rotina.dart';
import '../guia/servicos.dart';
import '../reuniao/quando_reuniao.dart';
import '../viver/seu_dia.dart' show contasDeHoje, MeuDia;
import 'afazeres_provider.dart' show Afazer, afazeresProvider;
import 'comida_provider.dart';
import 'cuidar_provider.dart';
import 'extra_provider.dart';
import 'plano_alimentar_provider.dart';
import 'relogio_provider.dart';
import 'reuniao_provider.dart' show reuniaoProvider;
import 'seu_dia_provider.dart' show contasDoMesTodasProvider;
import 'treino_provider.dart';

export '../guia/encaixe_afazeres.dart';
export '../guia/passos_guia.dart';
export '../guia/rotina.dart';
export '../guia/servicos.dart';

/// {passo do guia: (refeições do plano que servem, nome no diário)}.
const refeicaoDoGuia = {'cafe': (['cafe'], 'Café da manhã'), 'alm': (['almoco'], 'Almoço'), 'lanche': (['lt', 'lm'], 'Lanche'), 'jantar': (['jantar'], 'Jantar')};

/// O que comer agora, sempre a partir do plano alimentar da pessoa.
class PratoGuia {
  const PratoGuia({this.linhas = const [], this.receitas = const [], this.qual = 0, this.vemPronto = false, this.perguntar = false, this.semPlano = false});
  final List<LinhaPlano> linhas;
  final List<Receita> receitas;
  final int qual;

  /// Já feito pela casa: o plano só diz como montar o prato.
  final bool vemPronto;

  /// Falta dizer quem faz.
  final bool perguntar;

  /// Ainda não há plano alimentar: o guia lembra de comer, sem inventar o quê.
  final bool semPlano;
  Receita? get receita => vemPronto || receitas.isEmpty ? null : receitas[qual % receitas.length];
  String get _nomes {
    final t = junta([for (final x in linhas) trocas[x.comida]!.nome.toLowerCase()]);
    return t.isEmpty ? 'O que está no seu plano' : '${t[0].toUpperCase()}${t.substring(1)}';
  }

  Itens get itens => receita?.itens ?? itensDoPlano(linhas);
  String get nome => semPlano
      ? 'Coma algo de verdade. Com o seu plano alimentar, eu digo o que e como fazer'
      : perguntar
      ? 'Pronto ou feito por você'
      : vemPronto
          ? 'Já vem pronto. É só montar o prato'
          : receita?.nome ?? _nomes;
}

class EstadoGuia {
  EstadoGuia({required this.r, required this.d, required this.dia, required this.minuto, required this.x, required this.pratos, required this.plano, this.afazeres = const [], String Function(Afazer x)? comQuem}) : base = passosDoDia(r, dia, d: d, x: x) {
    passos = comAfazeres(r, dia, base, afazeres, d: d, minuto: minuto, comQuem: comQuem);
  }
  final Rotina r;

  /// O que a pessoa marcou, mais o que os outros módulos já sabem.
  final DiaGuia d;
  final DateTime dia;
  final int minuto;
  final DadosGuia x;
  final Map<String, PratoGuia> pratos;
  final MeuPlano? plano;

  /// Os do dia, ainda por fazer.
  final List<Afazer> afazeres;

  /// O dia sem os afazeres, e o dia já com eles nos horários livres.
  final List<PassoGuia> base;
  late final List<PassoGuia> passos;
  List<Afazer> get foraDoGuia => [for (final x in afazeres) if (!passos.any((p) => p.afazer == x.chave)) x];
  late final PassoGuia? agora = passoDeAgora(passos, d, minuto);
  PassoGuia? get depois {
    final a = agora;
    return a == null ? null : passos.where((p) => p.chave != a.chave && !d.acabou(p.chave) && p.inicio >= a.inicio).firstOrNull;
  }

  int get feitos => d.fim.values.where((v) => v == 'fez').length;
}

PratoGuia? _prato(MeuPlano? m, String k, DiaGuia d, {required bool util}) {
  if (m == null) return null;
  if (!m.pronto || !m.podeMontar) return const PratoGuia(semPlano: true);
  final ref = refeicaoDoGuia[k]!.$1.where(m.dia.refeicoes.containsKey).firstOrNull;
  if (ref == null) return null;
  final linhas = m.dia.refeicoes[ref]!, pronto = (k == 'alm' && util) || (k == 'jantar' && d.jantar == 'pronto');
  return PratoGuia(
    linhas: linhas, vemPronto: pronto, perguntar: k == 'jantar' && d.jantar.isEmpty, qual: d.troca(k),
    receitas: pronto || m.rascunho ? const [] : receitasQueCombinam(receitasDaRefeicao(m.p, m.m.momento, m.m.todas, ref, linhas, quantas: 30, tem: m.tem), linhas),
  );
}

/// null enquanto as respostas da pessoa não chegaram.
final guiaProvider = Provider<EstadoGuia?>((ref) {
  final c = ref.watch(cuidarProvider).valueOrNull;
  if (c == null) return null;
  final agora = ref.watch(relogioProvider), dia = diaDoGuia(agora), r = Rotina(c.secao('rotina')), hoje = c.dia(dia);
  var d = DiaGuia((hoje['guia'] as Map?)?.cast<String, dynamic>() ?? const {});
  final plano = ref.watch(meuPlanoProvider), treino = ref.watch(meuTreinoProvider), emJejum = ref.watch(minhaComidaProvider)?.emJejum ?? false;
  final util = r.servicos ? !r.cozinha(dia, d) || foraNaHoraDeCozinhar(d) : r.fora && dia.weekday <= DateTime.friday;
  // Refeição ou treino marcado em outra parte do app já conta aqui.
  final comeu = {for (final x in (hoje['refeicoes'] as List?) ?? const []) '${(x as Map)['q']}'};
  for (final e in refeicaoDoGuia.entries) {
    if (comeu.contains(e.value.$2) && !d.acabou(e.key)) d = d.terminar(e.key, 'fez');
  }
  if (((hoje['treinos'] as List?) ?? const []).isNotEmpty && !d.acabou('mexer')) d = d.terminar('mexer', 'fez');

  final pratos = <String, PratoGuia>{for (final k in refeicaoDoGuia.keys) if (!emJejum) if (_prato(plano, k, d, util: util) case final p?) k: p};
  final reuniao = ref.watch(reuniaoProvider).valueOrNull, lista = ref.watch(afazeresProvider).valueOrNull;
  return EstadoGuia(
    r: r, d: d, dia: dia, minuto: minutoDoGuia(agora), pratos: pratos, plano: plano, afazeres: lista?.doDia(dia) ?? const [], comQuem: lista?.comQuem,
    x: dadosDoTreino(treino, d,
        comidas: {for (final e in pratos.entries) e.key: e.value.nome},
        pausa: ref.watch(extraProvider).valueOrNull?.titulo ?? '',
        reuniao: reuniao == null ? null : _reuniaoEm(dia, reuniao.hora, reuniao.mudou),
        contas: contasDeHoje(ref.watch(contasDoMesTodasProvider), agora).length,
        lazer: MeuDia(hoje['seu_dia']).extras.map((e) => e.titulo).firstOrNull ?? ''),
  );
});

/// O minuto da reunião neste dia; null quando não é nele.
int? _reuniaoEm(DateTime dia, int hora, Map<String, dynamic>? mudou) {
  final d = proximasReunioes(dia, hora, mudou, quantas: 1).where((x) => x.year == dia.year && x.month == dia.month && x.day == dia.day).firstOrNull;
  return d == null ? null : d.hour * 60 + d.minute;
}

DadosGuia dadosDoTreino(MeuTreino? t, DiaGuia d, {Map<String, String> comidas = const {}, String pausa = '', int? reuniao, int contas = 0, String lazer = ''}) {
  final conversou = t != null && t.perfil.conversou, s = conversou ? t.escolha.sugerir(d.como.isEmpty ? (t.chegou.isEmpty ? 'bem' : t.chegou) : d.como) : null;
  return DadosGuia(
    exercicio: s?.titulo ?? 'Exercício',
    minutosExercicio: s?.minutos ?? 10,
    textoExercicio: s == null ? 'O Ultrax precisa conhecer você uma vez. Depois, ele escolhe por você.' : [if (s.porque.isNotEmpty) s.porque.first, 'Eu mostro, você faz.'].join(' '),
    podeBicicleta: conversou && !t.perfil.alerta,
    comidas: comidas, pausa: pausa, reuniao: reuniao, contas: contas, lazer: lazer,
  );
}

extension AcoesGuia on WidgetRef {
  CuidarNotifier get _c => read(cuidarProvider.notifier);

  Future<void> guardarRotina(Mapa campos) => _c.guardarSecao('rotina', campos);

  /// Guarda e devolve como desfazer.
  Future<void> Function() mudarGuia(DiaGuia Function(DiaGuia d) muda) {
    final e = read(guiaProvider)!, c = _c, antes = _guardado(e.dia);
    c.guardarDia(e.dia, {'guia': muda(antes).m});
    return () => c.guardarDia(e.dia, {'guia': antes.m});
  }

  DiaGuia _guardado(DateTime dia) => DiaGuia((read(estadoCuidarProvider).dia(dia)['guia'] as Map?)?.cast<String, dynamic>() ?? const {});

  /// "Comi": marca no guia e entra no diário da Alimentação, uma vez só.
  Future<void> Function() comi(String k) {
    final e = read(guiaProvider)!, c = _c, antes = _guardado(e.dia), prato = e.pratos[k], q = refeicaoDoGuia[k]!.$2, agora = read(relogioProvider);
    final refeicoes = [...(read(estadoCuidarProvider).dia(e.dia)['refeicoes'] as List?) ?? const []], itens = prato?.itens ?? const <String, double>{};
    final nova = itens.isNotEmpty && !refeicoes.any((x) => (x as Map)['q'] == q);
    c.guardarDia(e.dia, {
      'guia': antes.terminar(k, 'fez').m,
      if (nova) 'refeicoes': [...refeicoes, {'q': q, 't': prato?.receita?.nome ?? q, ...guardarItens(itens), 'quem': 'eu', 'h': horaTexto(agora)}],
    });
    return () => c.guardarDia(e.dia, {'guia': antes.m, if (nova) 'refeicoes': refeicoes});
  }
}
