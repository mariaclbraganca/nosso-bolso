/// Uma coleta contra tudo o que já foi guardado. Cada exame se compara com o
/// anterior dele, mesmo que tenha vindo em outro laudo.
library;

import 'exames.dart';

class ColetaComparada {
  ColetaComparada(this.exames, this.data) : coleta = exames.lista.where((e) => e.data == data).firstOrNull;
  final MeusExames exames;
  final DateTime data;
  final Exame? coleta;

  Iterable<String> get _aqui => coleta?.itens.keys ?? const [];

  /// O registro anterior a esta coleta; null = é o primeiro.
  (DateTime, Resultado)? antes(String k) => exames.historia(k).where((h) => h.$1.isBefore(data)).lastOrNull;

  /// O resultado mais novo que o desta coleta, quando ela é antiga.
  (DateTime, Resultado)? depois(String k) => exames.historia(k).where((h) => h.$1.isAfter(data)).lastOrNull;

  late final List<String> comparados = [for (final k in _aqui) if (antes(k) != null) k];
  late final List<String> primeiros = [for (final k in _aqui) if (antes(k) == null) k];

  /// Já registrados em outra coleta e fora desta: continua valendo o mais novo.
  late final List<String> naoVieram = [for (final k in exames.ultimo?.itens.keys ?? const <String>[]) if (!_aqui.contains(k)) k];

  String frase(String k) => fraseDaMudanca(k, antes(k)!.$2, coleta!.itens[k]!);

  String get fala => comparados.isEmpty
      ? 'Este laudo não tem nenhum exame com registro anterior. Guardei tudo para comparar no próximo.'
      : comparados.length == 1
          ? 'Comparei ${marcadores[comparados.single]!.nome} com o registro anterior.'
          : 'Comparei ${comparados.length} exames, cada um com o registro anterior dele.';
}
