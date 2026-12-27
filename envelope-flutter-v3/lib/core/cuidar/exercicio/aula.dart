/// As aulas do Ultrax: o que ele fala e a cena que acompanha cada frase.
library;

import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

typedef Seta = ({String caminho, bool duplo});

/// Um vídeo, um detalhe parado ou os dois lados: "assim não" e "assim sim".
class Cena {
  const Cena({this.video, this.close, this.parVideo, this.parClose, this.de, this.ate, this.ar = const [], this.seta, this.zoom});
  factory Cena.ler(Map<String, dynamic> m) {
    (String, String)? par(String k) => m[k] == null ? null : ('${m[k][0]}', '${m[k][1]}');
    final z = (m['z'] as String?)?.split(','), s = m['seta'] as List?;
    double porcento(String t) => double.parse(t.replaceAll('%', '')) / 100;
    return Cena(
      video: m['v'] as String?, close: m['c'] as String?, parVideo: par('par'), parClose: par('parc'),
      de: (m['de'] as num?)?.toDouble(), ate: (m['ate'] as num?)?.toDouble(),
      ar: m['ar'] is List ? [for (final x in m['ar'] as List) '$x'] : [if (m['ar'] != null) '${m['ar']}'],
      seta: s == null || '${s[0]}'.isEmpty ? null : (caminho: '${s[0]}', duplo: s.length > 1 && s[1] == 'duplo'),
      zoom: z == null ? null : (escala: double.parse(z[0]), x: porcento(z[1]), y: porcento(z[2])),
    );
  }
  final String? video, close;
  final (String, String)? parVideo, parClose;

  /// Trecho do vídeo, de 0 a 1; sem trecho, toca inteiro.
  final double? de, ate;

  /// Um texto fixo ou dois: puxar e soltar.
  final List<String> ar;
  final Seta? seta;
  final ({double escala, double x, double y})? zoom;

  bool get parada => de != null && ate! <= de!;

  /// Tem movimento para ver até o fim antes da próxima frase.
  bool get mexe => (video != null && !parada) || parVideo != null;

  double get ritmo => parVideo != null
      ? .6
      : de != null
          ? (_calmos.contains(video) ? 1 : .5)
          : _calmos.contains(video) && video != 'cachorroar' && video != 'prancha' ? 1 : (ar.isNotEmpty ? .5 : .7);

  /// Já gravados no ritmo da respiração.
  static const _calmos = {'cachorroar', 'prancha', 'criancaar', 'borbolar', 'frentear', 'paredepar', 'relaxa'};
}

class ParteAula {
  const ParteAula(this.titulo, this.falas);
  final String titulo;
  final List<({String texto, Cena cena})> falas;
}

class Aula {
  Aula(this.mov, Map<String, dynamic> m)
      : titulo = '${m['titulo']}', calma = m['calma'] == true, facil = '${m['facil']}', dificil = '${m['dificil']}',
        partes = [
          for (final p in m['partes'] as List)
            ParteAula('${p['titulo']}', [for (final f in p['falas'] as List) (texto: '${f['t']}', cena: Cena.ler((f['cena'] as Map).cast<String, dynamic>()))]),
        ],
        _tenta = (m['tenta'] as Map).cast<String, dynamic>();
  final String mov, titulo, facil, dificil;
  final bool calma;
  final List<ParteAula> partes;
  final Map<String, dynamic> _tenta;

  String get video => '${_tenta['video']}';
  String get convite => '${_tenta['fala']}';
  List<String> _l(String k) => [for (final x in _tenta[k] as List) '$x'];
  late final comandos = _l('comandos'), contagem = _l('contagem'), segue = _l('segue');

  /// O clipe tem os dois lados, um depois do outro.
  bool get doisLados => const {'inseto', 'perdig', 'joelho', 'agulha', 'arvore'}.contains(video);

  /// Aula de ficar parado: três respirações juntos antes de sair.
  bool get respira => _tenta['respiros'] != null;
  late final List<String> ar = [for (final p in partes) for (final f in p.falas) if (f.cena.ar.length == 2) f.cena.ar].firstOrNull ??
      (calma || mov == 'ponte' || mov == 'superh' || doisLados ? const ['Solte o ar', 'Puxe o ar'] : const ['Puxe o ar', 'Solte o ar']);
}

final aulasProvider = FutureProvider<Map<String, Aula>>((ref) async {
  final m = jsonDecode(await rootBundle.loadString('assets/exercicios/aulas.json')) as Map<String, dynamic>;
  return {for (final e in m.entries) e.key: Aula(e.key, e.value as Map<String, dynamic>)};
});
