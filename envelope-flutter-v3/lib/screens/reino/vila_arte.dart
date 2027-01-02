import 'dart:convert';
import 'dart:ui' as ui;
import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/reino/ficha.dart';
import '../../core/reino/mapa.dart';
import 'desenho.dart';

/// Os desenhos da Vila, lidos de um arquivo só e montados quando a tela pede.
class VilaArte {
  VilaArte(this._j);
  final Map<String, dynamic> _j;
  final _periodos = <String, ArteDoPeriodo>{};
  final _figuras = <Guardiao, Figura>{};
  final _interiores = <String, Desenho>{};

  Map<String, dynamic> get _padroes => _j['padroes'] as Map<String, dynamic>;

  ArteDoPeriodo periodo(String nome) => _periodos.putIfAbsent(nome, () {
        final p = _j['periodos'][nome] as Map<String, dynamic>, c = p['castelos'] as Map<String, dynamic>;
        return ArteDoPeriodo(Desenho(p['fundo'] as Map<String, dynamic>, _padroes), {for (final a in c.entries) a.key: Desenho(a.value as Map<String, dynamic>, _padroes)});
      });

  /// Desenho novo do guardião. Raposinha e Rabbit não têm: seguem com o desenho de sempre.
  Figura? figura(Guardiao g) {
    final j = _j['figuras'][g.name];
    return j == null ? null : _figuras.putIfAbsent(g, () => Figura(j as Map<String, dynamic>));
  }

  Desenho interior(String id) => _interiores.putIfAbsent(id, () => Desenho(_j['interiores'][id] as Map<String, dynamic>, _padroes));

  /// Cor do castelo ([qual]: telhado, fundo, destaque...).
  Color cor(String id, String qual) {
    final f = (_j['fichas'] as List).firstWhere((f) => f['id'] == id, orElse: () => null);
    final hex = f == null ? null : (f['cor'] as Map)[qual] as String?;
    return hex == null ? const Color(0xFFF6EEFB) : Color(0xFF000000 | int.parse(hex.substring(1), radix: 16));
  }
}

class ArteDoPeriodo {
  ArteDoPeriodo(this.fundo, this.castelos);
  final Desenho fundo;
  final Map<String, Desenho> castelos;

  /// Foto da parte parada do mapa. Parado, o app pinta a foto, que é leve; só
  /// ao chegar perto da porta volta ao desenho, para não borrar.
  ui.Image? chapa;
  double _feitaPara = 0;

  void prepararChapa(double pontosPorUnidade) {
    final alt = alturaDoMapa(fichasDoReino.length), k = pontosPorUnidade.clamp(1.0, 4000 / alt);
    if ((k - _feitaPara).abs() < .01) return;
    _feitaPara = k;
    try {
      final foto = gravar((c) {
        c.scale(k);
        fundo.pintarParado(c);
        for (final f in fichasDoReino) {
          castelos[f.id]?.pintarParado(c);
        }
      });
      chapa = foto.toImageSync((larguraDoMapa * k).ceil(), (alt * k).ceil());
    } catch (_) {
      chapa = null; // sem a foto, o mapa segue pintado pelo desenho
    }
  }
}

String? _lido;

final vilaArteProvider = FutureProvider<VilaArte>((ref) async {
  // Quando uma letra termina de chegar (a do app ou a dos símbolos), os textos
  // do mapa são refeitos: antes disso, saem com a letra reserva.
  void refazer() => ref.invalidateSelf();
  PaintingBinding.instance.systemFonts.addListener(refazer);
  ref.onDispose(() => PaintingBinding.instance.systemFonts.removeListener(refazer));
  return VilaArte(jsonDecode(_lido ??= await rootBundle.loadString('assets/vila/vila.json')) as Map<String, dynamic>);
});

/// A luz do mapa muda com a hora do dia.
String periodoDoDia(DateTime agora) => switch (agora.hour) { < 5 => 'noite', < 12 => 'manha', < 17 => 'tarde', < 19 => 'entardecer', _ => 'noite' };
