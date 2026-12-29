import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../cuidar/exercicio/adaptacao.dart';
import '../cuidar/exercicio/aulas_video.dart';
import '../cuidar/exercicio/caminhada.dart';
import '../cuidar/exercicio/corda.dart';
import '../cuidar/exercicio/escolha_treino.dart';
import '../cuidar/exercicio/evolucao.dart';
import '../cuidar/exercicio/perfil_treino.dart';
import '../cuidar/exercicio/protecao.dart';
import '../cuidar/exercicio/semana_treino.dart';
import '../cuidar/exercicio/semanas_dificeis.dart';
import '../cuidar/horarios.dart';
import '../services/cuidar_api_service.dart';
import 'comida_provider.dart';
import 'cuidar_provider.dart';
import 'jejum_provider.dart';
import 'relogio_provider.dart';
import 'usuarios_provider.dart';

/// O módulo Exercícios da própria pessoa, já com o tempo que passou conferido.
class MeuTreino {
  MeuTreino(this.cuidar, {required this.agora, DateTime? jejumDesde, bool semanaCheia = false}) {
    ad = Adaptacao(perfil);
    passarOTempo(ad, perfil, treinos, agora, comecou: comecou);
    semana = semanaDe(agora, perfil, ad, treinos);
    dia = DiaTreino(
      dorHoje: dorHoje, comeuHaPouco: _comeu, semanaCheia: semanaCheia, tipo: tipoDeHoje(agora, semana, treinos),
      horasSemComer: jejumDesde == null ? 0 : agora.difference(jejumDesde).inHours.clamp(0, 99),
    );
    escolha = Escolha(perfil, ad, dia);
  }
  final EstadoCuidar cuidar;
  final DateTime agora;
  late final Mapa _s = cuidar.secao('exercicios');
  late final PerfilTreino perfil = PerfilTreino(respostas: cuidar.secao('entrevista'), dados: _s);
  late final Adaptacao ad;
  late final List<DiaDaSemana> semana;
  late final DiaTreino dia;
  late final Escolha escolha;

  late final Mapa _hoje = cuidar.dia(agora);
  late final Mapa _chegada = (_hoje['chegada'] as Map?)?.cast<String, dynamic>() ?? const {};

  /// Como a pessoa disse que chegou hoje; vazio = ainda não disse.
  String get chegou => '${_chegada['como'] ?? ''}';
  List<String> get dorHoje => [for (final x in (_chegada['dor'] as List?) ?? const []) '$x'];
  bool get hojeNao => _hoje['depois'] == 'nao';

  late final List<TreinoFeito> treinos = [
    for (final e in cuidar.dias.entries)
      for (final t in (e.value['treinos'] as List?) ?? const []) TreinoFeito(DateTime.parse(e.key), (t as Map).cast<String, dynamic>()),
  ]..sort((a, b) => a.dia.compareTo(b.dia));
  List<TreinoFeito> get deHoje => [for (final t in treinos) if (soDia(t.dia) == soDia(agora)) t];

  DateTime? get comecou => DateTime.tryParse('${_s['inicio']}');
  int get numeroSemana => numeroDaSemana(comecou, agora);
  bool get voz => _s['voz'] != false;
  bool get musica => _s['musica'] != false;

  /// A caminhada ou a pedalada que está acontecendo agora, se houver.
  Caminhada? get andando => Caminhada.ler(_s['andando']);
  late final corda = Corda.de(_s['corda']);

  /// O desafio escolhido; vazio = nenhum.
  String get desafio => '${_s['desafio'] ?? ''}';
  DateTime? get desafioDesde => DateTime.tryParse('${_s['desafio_em']}');
  List<String> get desafiosFeitos => [for (final x in (_s['desafios_ok'] as List?) ?? const []) '$x'];
  List<String> get lugares => [for (final x in (_s['lugares'] as List?) ?? const []) '$x'];
  int get minutosDeBicicleta => ((_s['bike_min'] as num?)?.toInt() ?? 10).clamp(5, 60);
  int get minutosDeCaminhada => ((_s['cam_min'] as num?)?.toInt() ?? 10).clamp(5, 45);

  /// Comeu na última hora, se a conversa com a Alimentação estiver ligada.
  bool get _comeu => ligado(cuidar, 'comida') && [for (final r in (_hoje['refeicoes'] as List?) ?? const []) '${(r as Map)['h']}'].any((h) {
        final p = h.split(':').map(int.tryParse).toList();
        if (p.length != 2 || p.contains(null)) return false;
        final m = agora.hour * 60 + agora.minute - p[0]! * 60 - p[1]!;
        return m >= 0 && m < 60;
      });

  bool get conversaDaSweet => semanasDificeis({
        for (final e in cuidar.dias.entries) if ((e.value['chegada'] as Map?)?['como'] case final String c) e.key: c,
      }, agora, ultima: DateTime.tryParse('${_s['dificil_em']}'));

  // ── Evolução ─────────────────────────────────────────────────────────
  Map<String, bool> get quer => {for (final k in const ['med', 'foto', 'peso']) k: (_s['quer'] as Map?)?[k] == true};
  List<String> get medidasQueQuer => [if (quer['med']!) ...['cintura', 'braco', 'coxa'], if (quer['peso']!) 'peso'];
  List<Retrato> get retratos => [for (final r in (_s['retr'] as List?) ?? const []) Retrato.de((r as Map).cast<String, dynamic>())];
  Map<String, int> get gostos => {for (final e in ((_s['gost'] as Map?) ?? const {}).entries) '${e.key}': (e.value as num).round()};

  /// Minutos em cada semana do plano, da primeira até esta.
  List<int> get minutosPorSemana {
    final inicio = comecou;
    if (inicio == null) return const [];
    final l = List.filled(numeroSemana, 0);
    for (final t in treinos) {
      final n = numeroDaSemana(inicio, t.dia) - 1;
      if (n >= 0 && n < l.length) l[n] += t.minutos;
    }
    return l;
  }

  // ── Aulas em vídeo ───────────────────────────────────────────────────
  String get travaAula => perfil.alerta
      ? 'Você marcou um cuidado de saúde. As aulas ficam para depois de falar com um médico.'
      : '';
  List<String> dorNaAula(AulaVideo a) => partesComDor(a.forca, perfil, dia);
  bool leveParaHoje(AulaVideo a) => a.calma || !(perfil.leve || dia.jejumLongo);
  List<AulaVideo> aulasDe(String tema) => _aulas((a) => a.tema == tema && dorNaAula(a).isEmpty);

  /// Usam uma parte que dói: aparecem à parte, e a pessoa decide.
  List<AulaVideo> get aulasComCuidado => _aulas((a) => dorNaAula(a).isNotEmpty);
  List<AulaVideo> _aulas(bool Function(AulaVideo) quais) => travaAula.isNotEmpty
      ? const []
      : ([for (final a in aulasVideo) if (quais(a) && leveParaHoje(a)) a]
        ..sort((x, y) {
          final g = (gostos[y.id] ?? 0).compareTo(gostos[x.id] ?? 0);
          return g != 0 ? g : x.minutos.compareTo(y.minutos);
        }));
}

/// null enquanto as respostas não chegaram.
final meuTreinoProvider = Provider<MeuTreino?>((ref) {
  final c = ref.watch(cuidarProvider).valueOrNull;
  if (c == null) return null;
  final j = ref.watch(jejumAtivoProvider);
  return MeuTreino(
    c,
    agora: agoraVivo(ref),
    jejumDesde: ligado(c, 'jejum') ? j?.inicio : null,
    semanaCheia: ligado(c, 'contas') && ref.watch(contasDaSemanaProvider) >= contasSemanaCheia,
  );
});

/// Hoje pede força e ela ainda não foi feita? A Alimentação e o Jejum perguntam.
final diaDeForcaProvider = Provider<bool>((ref) {
  final m = ref.watch(meuTreinoProvider);
  return m != null && m.perfil.conversou && !m.perfil.alerta && !m.hojeNao && m.dia.tipo == 'forca' && !m.deHoje.any((t) => t.forca);
});

/// A meta somada da casa e o encontro. Só totais e "cuidou de si hoje".
class FamiliaCuidando {
  const FamiliaCuidando(this._m);
  final Mapa _m;
  int get somados => (_m['somados'] as num?)?.round() ?? 0;
  int get meta => (_m['meta'] as num?)?.round() ?? 0;
  bool get participo => _m['participo'] == true;
  List<String> get hoje => [for (final x in (_m['hoje'] as List?) ?? const []) '$x'];
}

final familiaCuidandoProvider = FutureProvider.autoDispose<FamiliaCuidando>((ref) async => FamiliaCuidando(await ref.watch(cuidarApiProvider).familiaCuidando()));

/// O que o app antigo registrava, só para aparecer no histórico.
final treinosAntigosProvider = FutureProvider.autoDispose<List<Mapa>>((ref) async {
  final eu = ref.watch(perfilUsuarioLogadoProvider).valueOrNull?['id'] as String?;
  return eu == null ? const [] : ref.watch(cuidarApiProvider).treinosAntigos(eu);
});
