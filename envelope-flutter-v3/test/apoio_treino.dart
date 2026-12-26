import 'package:flutter/widgets.dart' show SizedBox;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/core/cuidar/exercicio/aula.dart';
import 'package:nosso_bolso_v3/core/providers/comida_provider.dart';
import 'package:nosso_bolso_v3/core/services/aparelho_cuidar.dart';
import 'package:nosso_bolso_v3/core/services/midia_treino.dart';
import 'package:nosso_bolso_v3/screens/cuidar/exercicios/exercicios_screen.dart';
import 'apoio_comida.dart';

export 'apoio_comida.dart';

/// Voz e vídeo de mentira: anota o que seria falado e nunca abre vídeo.
class MidiaFalsa extends MidiaTreino {
  final falas = <String>[];
  String? tocando;
  bool acesa = false;
  @override
  Future<bool> dizer(List<String> frases, {double ritmo = 1}) async {
    falas.addAll(frases);
    return true;
  }

  @override
  Future<void> calar() async {}
  @override
  Future<void> segurar(bool pausa) async {}
  @override
  Future<void> musica(String? qual) async => tocando = qual;
  @override
  Future<void> telaAcesa(bool sim) async => acesa = sim;
  @override
  Future<void> parar() async => tocando = null;
}

const respostas = <String, dynamic>{
  'obj': ['vida'], 'saude': ['nenhum'], 'dores': <String>[], 'mente': [1, 0, 1], 'casa': ['cad'], 'quando': ['trabalho'], 'para': ['tempo'], 'sent': ['8'], 'junto': ['sim'],
};

/// Quem já fez a entrevista e a descoberta.
Map<String, dynamic> treinando({Map<String, dynamic> entrevista = const {}, Map<String, dynamic> ex = const {}, int semanas = 0}) => {
      'entrevista': {...respostas, ...entrevista},
      'exercicios': {'ok': true, 'inicio': diaTexto(7 * semanas), 'min': 5, 'nv': {'pernas': 0, 'empurrar': 0}, 'cont': 9, 'cont0': 9, ...ex},
    };

Map<String, dynamic> treinoFeito({String p = 'forca', String? como = 'melhor', int min = 5, List<Map<String, dynamic>> mud = const []}) =>
    {'p': p, 'y': '', 't': p == 'forca' ? 'Força de corpo todo' : 'Costas e ombros', 'min': min, 'forca': p == 'forca', 'gosto': 'bom', 'parou': false, 'mud': mud, if (como != null) 'como': como};

Future<ProviderContainer> abrirTreino(WidgetTester t, ApiFalsa api, {MidiaFalsa? midia, double largura = 390, double texto = 1, int contas = 0, List<Override> mais = const []}) async {
  late final Map<String, Aula> aulas;
  await t.runAsync(() async {
    final c = ProviderContainer();
    aulas = await c.read(aulasProvider.future);
    c.dispose();
  });
  return abrirJejum(t, api, largura: largura, texto: texto, tela: const ExerciciosScreen(), mais: [
    midiaTreinoProvider.overrideWithValue(midia ?? MidiaFalsa()),
    aparelhoProvider.overrideWithValue(AparelhoFalso()),
    aulasProvider.overrideWith((_) => aulas),
    contasDaSemanaProvider.overrideWithValue(contas),
    ...mais,
  ]);
}

/// Desmonta tudo: nenhum relógio de treino pode ficar para trás.
Future<void> fechar(WidgetTester t) async {
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(seconds: 6));
}
