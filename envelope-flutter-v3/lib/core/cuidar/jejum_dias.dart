/// O histórico do jejum visto por dia. Descanso conta igual a jejum.
library;

import 'horarios.dart';

/// Um jejum gravado (linha de `jejum_registros`).
class RegistroJejum {
  const RegistroJejum({required this.id, required this.inicio, this.fim, this.meta});

  final String id;
  final DateTime inicio;
  final DateTime? fim;
  final double? meta;

  bool get ativo => fim == null;
  double get horas => fim == null ? 0 : fim!.difference(inicio).inMinutes / 60;

  static RegistroJejum? ler(Map<String, dynamic> m) {
    final ini = DateTime.tryParse('${m['iniciado_em']}')?.toLocal();
    final fim = DateTime.tryParse('${m['finalizado_em']}')?.toLocal();
    if (ini == null || (fim == null && m['status'] != 'em_andamento')) return null;
    return RegistroJejum(id: '${m['id']}', inicio: ini, fim: fim, meta: (m['meta_horas'] as num?)?.toDouble());
  }

  static List<RegistroJejum> lista(Iterable<Map<String, dynamic>> linhas) =>
      [for (final m in linhas) ler(m)].nonNulls.toList()..sort((a, b) => a.inicio.compareTo(b.inicio));
}

/// Um dia: o jejum que terminou nele, a água e se foi descanso.
class DiaJejum {
  const DiaJejum({required this.data, this.registro, this.agua, this.descanso = false});

  final DateTime data;
  final RegistroJejum? registro;
  final int? agua;
  final bool descanso;

  double get horas => registro?.horas ?? 0;
  bool get cuidado => registro != null || descanso;

  /// Menos horas que o planejado: aparece em outra cor, sem ser falha.
  bool get menosHoras => registro != null && registro!.meta != null && horas + .01 < registro!.meta!;
}

/// Os [quantos] dias até hoje, do mais antigo ao mais novo.
List<DiaJejum> diasDoJejum(
  List<RegistroJejum> registros,
  Map<String, Map<String, dynamic>> dias,
  DateTime hoje, {
  int quantos = 7,
}) {
  final porDia = <String, RegistroJejum>{};
  for (final r in registros) {
    if (r.fim == null) continue;
    final k = chaveDia(r.fim!);
    final outro = porDia[k];
    if (outro == null || r.horas > outro.horas) porDia[k] = r; // dois no dia: vale o mais longo
  }
  return [
    for (var i = quantos - 1; i >= 0; i--)
      () {
        final d = somaDias(soDia(hoje), -i), k = chaveDia(d), extra = dias[k];
        final r = porDia[k];
        return DiaJejum(
          data: d,
          registro: r,
          agua: (extra?['agua_ml'] as num?)?.round(),
          descanso: r == null && extra?['descanso'] == true,
        );
      }(),
  ];
}

/// Dias cuidados desde sempre: cada dia vale um, com jejum ou descanso.
int diasCuidados(List<RegistroJejum> registros, Map<String, Map<String, dynamic>> dias) => {
      for (final r in registros)
        if (r.fim != null) chaveDia(r.fim!),
      for (final e in dias.entries)
        if (e.value['descanso'] == true) e.key,
    }.length;

const conquistasJejum = [(1, '1º dia'), (7, '1 semana'), (14, '2 semanas'), (30, '1 mês')];

int proximaConquista(int cuidados) =>
    [3, 7, 14, 30, 60, 90, 180, 365].firstWhere((n) => n > cuidados, orElse: () => (cuidados ~/ 365 + 1) * 365);

/// Trechos do dia [data] em jejum, em minutos desde a meia-noite.
List<(int, int)> trechosDoDia(List<RegistroJejum> registros, DateTime data, DateTime agora) {
  final ini = soDia(data), fim = somaDias(ini, 1);
  int minuto(DateTime d) => d.isBefore(ini) ? 0 : !d.isBefore(fim) ? 1440 : d.hour * 60 + d.minute;
  return [
    for (final r in registros)
      if (r.inicio.isBefore(fim) && (r.fim ?? agora).isAfter(ini))
        if (minuto(r.fim ?? agora) > minuto(r.inicio)) (minuto(r.inicio), minuto(r.fim ?? agora)),
  ];
}

/// Média de água dos dias anotados; null se ninguém anotou.
int? mediaAgua(List<DiaJejum> dias) {
  final l = [for (final d in dias) if ((d.agua ?? 0) > 0) d.agua!];
  return l.isEmpty ? null : (l.reduce((a, b) => a + b) / l.length / 50).round() * 50;
}
