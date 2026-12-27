import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../cuidar/alimentos.dart';
import '../cuidar/anamnese.dart';
import '../cuidar/cardapio.dart';
import '../cuidar/exames.dart';
import '../cuidar/horarios.dart';
import 'casa_provider.dart';
import 'cuidar_provider.dart';
import 'fixos_provider.dart';
import 'jejum_provider.dart';
import 'treino_provider.dart';

/// Quantas contas a vencer em sete dias fazem uma semana cheia.
const contasSemanaCheia = 5;

final contasDaSemanaProvider = Provider<int>((ref) {
  final hoje = DateTime.now().day;
  return ref
      .watch(fixosMesAtualProvider)
      .where((f) => f['pago'] != true && f['dia_vencimento'] is int && f['dia_vencimento'] >= hoje && f['dia_vencimento'] <= hoje + 7)
      .length;
});

/// Os módulos conversam, e cada conversa tem chave. Começam ligadas.
bool ligado(EstadoCuidar e, String qual) => e.secao('ligacoes')[qual] != false;

bool fezForcaEm(EstadoCuidar e, DateTime d) => ((e.dia(d)['treinos'] as List?) ?? const []).any((t) => (t as Map)['forca'] == true);

class RefeicaoFeita {
  const RefeicaoFeita(this.json, this.itens);
  final Mapa json;
  final Itens itens;
  String get qual => '${json['q'] ?? ''}';
  String get nome => '${json['t'] ?? ''}';
  String get hora => '${json['h'] ?? ''}';
  String get quem => '${json['quem'] ?? 'eu'}';
  String? get foto => json['foto'] as String?;
}

/// Tudo da Alimentação da própria pessoa, pronto para as telas.
class MinhaComida {
  MinhaComida({required this.cuidar, required this.casa, required this.caderno, required List<Exame> exames, required this.agora, required this.emJejum, required this.fezForca, required this.diaDeForca, required this.semanaCheia}) {
    eu = Anamnese(respostas: cuidar.secao('anamnese'), comida: _c, saude: (cuidar.secao('entrevista')['saude'] as List?) ?? const []);
    this.exames = MeusExames(exames, freio: eu.freio);
  }
  final EstadoCuidar cuidar;
  final Casa casa;
  final List<Receita> caderno;
  final DateTime agora;
  final bool emJejum, fezForca, diaDeForca, semanaCheia;
  late final Anamnese eu;
  late final MeusExames exames;
  late final Mapa _c = cuidar.secao('alimentacao');

  static const _sempreInicial = [
    {'n': 'Pão com ovo e café', 'i': {'pao': 1, 'ovos': 1, 'cafe': 1}},
    {'n': 'Arroz, feijão, frango e salada', 'i': {'arroz': 4, 'feijao': 1, 'frango': 1, 'salada': 1}},
    {'n': 'Iogurte com banana e aveia', 'i': {'iogurte': 1, 'banana': 1, 'aveia': 2}},
  ];

  bool get calorias => _c['kcal'] == true && !eu.semCalorias;
  bool get guardaFotos => _c['fotos'] == true;
  bool get avisaCasa => _c['avisa_casa'] == true;
  String get meta => const ['fruta', 'verde', 'feijao'].contains(_c['meta']) ? _c['meta'] as String : 'fruta';
  int? get lembreteExame => (_c['lembrete_exame'] as num?)?.round();
  List<({String n, Itens i})> get sempre =>
      [for (final s in (_c['sempre'] as List?) ?? _sempreInicial) (n: '${(s as Map)['n']}', i: itensDe(s['i']))];

  List<RefeicaoFeita> refeicoesDe(DateTime d) => [
        for (final r in (cuidar.dia(d)['refeicoes'] as List?) ?? const []) RefeicaoFeita((r as Map).cast<String, dynamic>(), itensDe(r['i'])),
      ];
  late final List<RefeicaoFeita> hoje = refeicoesDe(agora);
  Set<Grupo> gruposDoDia(DateTime d) => {for (final r in refeicoesDe(d)) ...gruposDe(r.itens)};
  late final Set<Grupo> gruposHoje = gruposDoDia(agora);
  Itens get somaHoje {
    final t = <String, double>{};
    for (final r in hoje) {
      r.itens.forEach((k, v) => t[k] = (t[k] ?? 0) + v);
    }
    return t;
  }

  /// Os últimos sete dias, terminando hoje.
  late final List<DateTime> semana = [for (var i = 6; i >= 0; i--) somaDias(soDia(agora), -i)];
  int diasCom(Grupo g) => semana.where((d) => gruposDoDia(d).contains(g)).length;
  int get juntos => semana.fold(0, (t, d) => t + refeicoesDe(d).where((r) => r.quem != 'eu').length);

  late final Momento momento = Momento(
    hora: agora.hour, tem: casa.itens, evita: eu.evita, naoGosta: eu.naoGosta, gruposHoje: gruposHoje, feitas: [for (final r in hoje) r.qual],
    emJejum: emJejum, fezForca: fezForca, diaDeForca: diaDeForca && !fezForca, semanaCheia: semanaCheia, alvos: exames.alvos,
    mesExame: exames.ultimo == null ? null : mesLongo(exames.ultimo!.data), freio: exames.pausa.isNotEmpty ? exames.pausa : eu.freio, anticoagulante: eu.anticoagulante,
    comidas: casa.situacao, perto: casa.pertoDeEstragar(agora), recentes: {for (var i = 0; i < 3; i++) for (final r in refeicoesDe(somaDias(soDia(agora), -i))) r.nome},
  );
  List<Receita> get todas => [...receitasBase, ...caderno];
  late final List<Receita> ideias = planejar(momento, todas);
}

/// null enquanto as respostas não chegaram.
final minhaComidaProvider = Provider<MinhaComida?>((ref) {
  final c = ref.watch(cuidarProvider).valueOrNull;
  if (c == null) return null;
  final agora = DateTime.now(), comida = ligado(c, 'comida');
  return MinhaComida(
    cuidar: c,
    casa: ref.watch(casaProvider).valueOrNull ?? const Casa({}),
    caderno: ref.watch(cadernoProvider),
    exames: ref.watch(examesProvider).valueOrNull ?? const [],
    agora: agora,
    emJejum: ref.watch(jejumAtivoProvider) != null,
    fezForca: comida && fezForcaEm(c, agora),
    diaDeForca: comida && ref.watch(diaDeForcaProvider),
    semanaCheia: ligado(c, 'contas') && ref.watch(contasDaSemanaProvider) >= contasSemanaCheia,
  );
});
