/// O que o módulo Exercícios sabe da pessoa e do dia.
library;

import 'movimentos.dart';

/// Pedem conversa com o médico antes de treinar.
const casosDeCuidado = ['peito', 'ar', 'tont', 'cor', 'diab', 'rim', 'grav', 'cir'];
const duracoes = [3, 5, 10, 20];

List<String> _l(Object? v) => [for (final x in (v as List?) ?? const []) '$x'];

class PerfilTreino {
  PerfilTreino({this.respostas = const {}, this.dados = const {}});

  /// Seções guardadas: a entrevista (dividida com o Jejum) e a dos exercícios.
  final Map<String, dynamic> respostas, dados;

  List<String> r(String id) => _l(respostas[id]);
  String? primeira(String id) => r(id).firstOrNull;
  bool tem(String id, String v) => r(id).contains(v);

  bool get conversou => dados['ok'] == true;

  /// Só respiração até o médico liberar.
  bool get alerta => casosDeCuidado.any(r('saude').contains) && respostas['medico_treino'] != true;
  List<String> get casos => [for (final k in r('saude')) if (casosDeCuidado.contains(k)) k];
  bool get temCaso => casosDeCuidado.any(r('saude').contains);

  /// Treino sempre no passo mais leve.
  bool get leve => temCaso || tem('saude', 'pref') || r('saude').isEmpty;

  /// As dores de sempre e as que apareceram no treino e ainda não passaram.
  List<String> get dores => {...r('dores'), ...protege}.toList();
  List<String> get protege => _l(dados['protege']);
  bool get temCadeira => tem('casa', 'cad');
  int get minimo => (dados['min'] as num?)?.round() ?? 5;
  String get confianca => '${dados['conf'] ?? ''}';

  List<int?> get mente => [for (final x in (respostas['mente'] as List?) ?? const []) (x as num?)?.round()];

  /// 0 = semanas boas, 3 = muito pesadas.
  double get peso => mente.isEmpty ? 0 : mente.fold(0, (t, x) => t + (x ?? 0)) / 3;

  Map<String, int> _niveis(Object? v) => {for (final e in ((v as Map?) ?? const {}).entries) '${e.key}': (e.value as num).round()};

  /// Descoberta do corpo por grupo: -1, 0 ou 1. A do começo não muda.
  Map<String, int> get niveis => _niveis(dados['nv']);
  Map<String, int> get niveisComeco => _niveis(dados['nv0'] ?? dados['nv']);
  int get sentar => (dados['cont'] as num?)?.round() ?? 0;
  int get sentarComeco => (dados['cont0'] as num?)?.round() ?? 0;
  bool get sentadoDemais => tem('sent', '6') || tem('sent', '8');

  /// Só para quem quer dividir a meta; ninguém vê detalhe.
  bool get naFamilia => !tem('junto', 'nao');
}

/// O que os outros módulos contaram e como a pessoa chegou agora.
class DiaTreino {
  const DiaTreino({this.dorHoje = const [], this.horasSemComer = 0, this.comeuHaPouco = false, this.semanaCheia = false, this.tipo = 'forca'});
  final List<String> dorHoje;

  /// Só quando a ligação com o Jejum está ligada.
  final int horasSemComer;
  final bool comeuHaPouco, semanaCheia;

  /// O que a semana pede hoje: forca, yoga ou respirar.
  final String tipo;

  bool get jejumLongo => horasSemComer >= 14;

  DiaTreino comDor(List<String> dor) =>
      DiaTreino(dorHoje: dor, horasSemComer: horasSemComer, comeuHaPouco: comeuHaPouco, semanaCheia: semanaCheia, tipo: tipo);
}

/// Este movimento é seguro para a pessoa hoje?
bool serve(String mov, PerfilTreino p, DiaTreino d) {
  final m = movimentos[mov];
  if (m == null || (m.cadeira && !p.temCadeira)) return false;
  if (m.forca.any((x) => p.dores.contains(x) || d.dorHoje.contains(x))) return false;
  return !(m.cabecaBaixa && (d.jejumLongo || d.comeuHaPouco || p.leve));
}
