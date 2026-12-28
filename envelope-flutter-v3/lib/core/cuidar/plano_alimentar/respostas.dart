/// O que a pessoa respondeu na entrevista do plano, junto do que o app já sabe
/// dela. Daqui saem os freios, o que nunca entra no prato e a conta de energia.
library;

import '../alimentos.dart' show junta;
import '../anamnese.dart';
import 'perguntas.dart';
import 'remedios.dart';
import 'trocas.dart';

const _freios = {'diab': 'diabetes', 'rim': 'doença dos rins', 'cor': 'doença do coração', 'grav': 'gravidez ou amamentação', 'bari': 'cirurgia bariátrica'};

/// O que já foi contado no retrato vem marcado; saúde e remédio a pessoa confere.
Map<String, dynamic> respostasDoRetrato(Anamnese a) {
  String? de(Map<String, String> m, String? k) => m[k];
  List<String> varias(Map<String, String> m, List<String> l) => [for (final k in l) if (m.containsKey(k)) m[k]!];
  final cond = varias(const {'pressao': 'pressao', 'colest': 'colest', 'estom': 'estom', 'bari': 'bari', 'diab': 'diab', 'rim': 'rim', 'cor': 'cor', 'grav': 'grav'}, {...a.condicao, ...a.saude}.toList());
  final alerg = varias(const {'leite': 'leite', 'gluten': 'gluten', 'ovo': 'ovo', 'peixe': 'peixe'}, a.evita);
  final evita = varias(const {'legumes': 'legumes', 'ovos': 'ovo', 'iogurte': 'leite', 'frango': 'carne'}, a.naoGosta);
  final rem = varias(const {'metf': 'metf', 'omep': 'omep', 'anti': 'coag', 'press': 'outro', 'outro': 'outro'}, a.remedio).toSet().toList();
  return {
    if (de(const {'energia': 'energia', 'forca': 'forca', 'melhor': 'natural'}, a.objetivo) case final x?) 'obj': x,
    if (de(const {'sentado': 'sentado', 'pe': 'pe', 'esforco': 'carga'}, a.rotina) case final x?) 'dia': x,
    if (cond.isNotEmpty) 'cond': cond,
    if (rem.isNotEmpty) 'rem': rem,
    if (alerg.isNotEmpty) 'alerg': alerg,
    if (evita.isNotEmpty) 'evita': evita,
    if (a.evita.contains('carne') && a.evita.contains('peixe')) 'mcarne': 'nao',
  };
}

class RespostasPlano {
  RespostasPlano(this.r, this.eu, {this.exameEmPausa = false, this.trocasFeitas = const {}});
  final Map<String, dynamic> r;
  final Anamnese eu;

  /// O último exame pede o médico antes de mudar a comida.
  final bool exameEmPausa;
  final Map<String, String> trocasFeitas;

  String? um(String k) => r[k] is String ? r[k] as String : null;
  num? numero(String k) => r[k] is num ? r[k] as num : null;
  List<String> varias(String k) => r[k] is List ? [for (final x in r[k] as List) '$x'] : const [];
  bool tem(String k, String x) => varias(k).contains(x);
  bool respondeu(String k) => r[k] != null;

  late final List<RemedioDaPessoa> remedios = [if (tomaRemedio) for (final x in (r['quais'] as List?) ?? const []) if (x is Map) RemedioDaPessoa.deJson(x)];
  bool usa(String classe) => tem('rem', classe) || remedios.any((x) => x.cuidado == classe);
  bool usaNome(String n) => remedios.any((x) => x.nome == n);
  bool get tomaRemedio => varias('rem').any((x) => x != 'nada');

  List<PerguntaPlano> get visiveis => [for (final p in perguntasPlano) if (tomaRemedio || (p.chave != 'quais' && p.chave != 'horarem')) p];
  int get respondidas => visiveis.where((p) => respondeu(p.chave)).length;

  num get idade => eu.idade ?? 0;
  num get altura => eu.altura ?? 0;
  num get peso => eu.peso ?? 0;
  bool get temCorpo => idade > 0 && altura > 0 && peso > 0;
  double get imc => peso / (altura * altura / 10000);
  bool get sofre => um('sofre') == 'as' || um('sofre') == 'muito';

  /// Gramas e energia escondidos para quem sofre com números.
  bool get semNumeros => sofre || eu.semCalorias;

  /// Com qualquer um destes, o plano sai sem quantidades.
  late final List<String> freios = {
    for (final e in _freios.entries) if (tem('cond', e.key)) e.value,
    ...eu.graves,
    if (eu.condicao.contains('bari')) 'cirurgia bariátrica',
    if (idade > 0 && idade < 19) 'idade menor que 19 anos',
    if (um('mudou') == 'perdi') 'perda de peso sem querer',
    if (usa('glic') && !tem('cond', 'diab')) 'remédio que baixa o açúcar do sangue',
    if (temCorpo && idade >= 19 && imc < 18.5) 'peso baixo para a altura',
    if (exameEmPausa) 'resultado do seu exame',
  }.toList();

  /// Sem estas duas não dá para saber se é seguro sugerir quantidade.
  List<String> get faltaSaude => [for (final k in const ['cond', 'rem']) if (!respondeu(k)) k];
  bool get faltaNome => tomaRemedio && remedios.isEmpty;

  /// A pessoa contou que glúten faz mal, mas pediu para ver o pão comum nas trocas.
  /// O plano nunca põe sozinho: só entra quando ela escolhe.
  bool get evitaGluten => tem('alerg', 'gluten') || tem('evita', 'gluten') || eu.evita.contains('gluten');
  bool get comeGluten => evitaGluten && tem('mesmo', 'gluten');
  List<String> comGluten(GrupoTroca g) => evitaGluten ? [for (final e in trocas.entries) if (e.value.grupo == g && e.value.tem('gluten') && !_proibida(e.key, gluten: true)) e.key] : const [];

  bool _proibida(String k, {bool gluten = false}) {
    final t = trocas[k]!, animal = t.tem('bicho');
    bool diz(String x) => tem('alerg', x) || tem('evita', x) || eu.evita.contains(x);
    if (t.tem('leite') && (diz('leite') || (eu.naoGosta.contains('iogurte') && (k == 'leite' || k == 'iogurte')))) return true;
    if (t.tem('gluten') && !gluten && evitaGluten) return true;
    if (t.tem('semgluten') && !evitaGluten) return true;
    if (t.tem('ovo') && (diz('ovo') || eu.naoGosta.contains('ovos'))) return true;
    if (t.tem('peixe') && diz('peixe')) return true;
    if (t.tem('amend') && tem('alerg', 'amend')) return true;
    if (animal && um('mcarne') == 'nao') return true;
    if (animal && !t.tem('peixe') && (eu.evita.contains('carne') || eu.naoGosta.contains('frango'))) return true;
    if (t.tem('vermelha') && tem('evita', 'carne')) return true;
    if (t.tem('cozido') && (tem('evita', 'legumes') || eu.naoGosta.contains('legumes'))) return true;
    if (t.tem('cru') && tem('evita', 'cru')) return true;
    if (t.tem('mole') && tem('sente', 'mole')) return true;
    if (t.tem('cheiro') && tem('sente', 'cheiro')) return true;
    return (t.grupo == GrupoTroca.fruta && eu.naoGosta.contains('fruta')) || eu.naoGosta.contains(k);
  }

  late final Map<GrupoTroca, List<String>> _podem = {
    for (final g in GrupoTroca.values) g: [for (final e in trocas.entries) if (e.value.grupo == g && !_proibida(e.key)) e.key],
  };
  List<String> podem(GrupoTroca g) => _podem[g]!;
  bool pode(String k) => podem(trocas[k]!.grupo).contains(k);

  /// Tudo o que pode entrar nesta linha do plano, do mesmo grupo primeiro.
  List<String> servem(String linha, GrupoTroca g) => [...podem(g), ...outrasQueServem(linha).where(pode)];
  bool aceita(String linha, GrupoTroca g, String k) => servem(linha, g).contains(k) || (comeGluten && comGluten(g).contains(k));

  /// A resposta escrita, para conferir e para a folha da consulta.
  String dita(PerguntaPlano p) {
    if (p.tipo == TipoPergunta.remedios) return remedios.isEmpty ? 'Você pulou esta' : junta([for (final x in remedios) '${x.nome} (${x.quando})']);
    final v = r[p.chave];
    if (v == null) return p.tipo == TipoPergunta.texto ? 'Nada a mais' : 'Você pulou esta';
    if (p.tipo == TipoPergunta.numero) return v == 0 ? 'Não come' : quantas(p, (v as num).toDouble(), semGramas: semNumeros);
    if (v is List) return junta([for (final x in v) opcao(p.chave, '$x')]);
    return p.opcoes.isEmpty ? '$v' : opcao(p.chave, '$v');
  }

  String opcao(String k, String x) => perguntasPlano.firstWhere((p) => p.chave == k).opcoes[x]?.split('\n').first ?? '';
}

const _pesos = {'marroz': 25, 'mfeijao': 100};

/// "4 e ½ colheres de arroz (112 g)", "½ concha de feijão (50 g)".
String quantas(PerguntaPlano p, double v, {bool semGramas = false}) {
  final i = v.floor(), meio = v > i;
  return '${i == 0 && meio ? '½' : meio ? '$i e ½' : '$i'} ${v > 1 ? p.unidades.$2 : p.unidades.$1}${semGramas || !_pesos.containsKey(p.chave) ? '' : ' (${(v * _pesos[p.chave]!).round()} g)'}';
}
