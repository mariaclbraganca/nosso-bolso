import 'dart:typed_data';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:nosso_bolso_v3/core/cuidar/alimentos.dart';
import 'package:nosso_bolso_v3/core/cuidar/despensa/comidas.dart';
import 'package:nosso_bolso_v3/core/cuidar/horarios.dart';
import 'package:nosso_bolso_v3/core/providers/comida_provider.dart';
import 'package:nosso_bolso_v3/core/services/aparelho_cuidar.dart';
import 'package:nosso_bolso_v3/screens/cuidar/alimentacao/alimentacao_screen.dart';
import 'apoio_jejum.dart';

export 'apoio_jejum.dart';

/// Celular de mentira: a foto, a voz e o PDF que o teste escolher.
class AparelhoFalso extends AparelhoCuidar {
  AparelhoFalso({this.fala, this.pdf, this.foto = 'C:/nao/existe.jpg'});
  String? fala, foto;
  Uint8List? pdf;
  final apagadas = <String?>[];
  @override
  Future<XFile?> fotografar({bool galeria = false, double largura = 1280}) async => foto == null ? null : XFile(foto!);
  @override
  Future<String?> ouvir(String convite) async => fala;
  @override
  Future<Uint8List?> abrirPdf() async => pdf;
  @override
  Future<Uint8List?> limparFoto(String c, {int lado = 1280}) async => fotoLimpa;
  Uint8List? fotoLimpa = Uint8List.fromList([1, 2, 3]);
  @override
  Future<Uint8List> ler(String c) async => Uint8List.fromList([1, 2, 3]);
  @override
  Future<String> guardarFoto(String c) async => '$c-guardada';
  final evolucao = <String>[];
  bool liberado = true;
  @override
  Future<void> guardarEvolucao(String c, int semana) async => evolucao.add(c);
  @override
  Future<List<String>> fotosEvolucao() async => [...evolucao];
  @override
  Future<bool> desbloquear() async => liberado;
  @override
  Future<void> apagarFotos({List<String> pastas = const []}) async => evolucao.clear();
  @override
  Future<void> apagar(String? c) async => apagadas.add(c);
}

String diaTexto([int atras = 0]) => chaveDia(somaDias(soDia(DateTime.now()), -atras));

Map<String, dynamic> casaCheia({Iterable<String>? tem, Map<String, dynamic> mais = const {}}) => {
      'alimentos': {
        for (final k in const ['ovos', 'frango', 'carne-bovina', 'feijao', 'arroz', 'cenoura', 'tomate', 'alface', 'batata', 'iogurte', 'banana', 'maca', 'aveia', 'leite', 'queijo-mussarela', 'pao-de-forma'])
          k: {'tem': (tem ?? itensDespensa.keys).contains(alimentos[comidas[k]!.prato]!.despensa) || (tem == null && alimentos[comidas[k]!.prato]!.despensa == null), 'em': diaTexto()},
        ...mais,
      },
      'despensa': {for (final k in itensDespensa.keys) k: {'tem': (tem ?? itensDespensa.keys).contains(k), 'em': diaTexto(), 'origem': 'cupom', 'duvida': false}},
      'mesa': <dynamic>[],
      'moradores': [
        {'id': 'u2', 'nome': 'Bia'},
        {'id': 'u3', 'nome': 'Caio'},
      ],
      'restricoes': <dynamic>[],
    };

/// Quem já respondeu tudo e está bem.
Map<String, dynamic> respondido({Map<String, dynamic> an = const {}, Map<String, dynamic> comida = const {}, List<String> saude = const ['nenhum']}) => {
      'entrevista': {'saude': saude},
      'anamnese': {'ok': true, 'idade': 38, 'altura': 170, 'cond': ['nada'], 'rem': ['nada'], 'rot': 'sentado', ...an},
      'alimentacao': {'obj': 'energia', ...comida},
    };

/// Entrevista do plano completa, de uma pessoa inventada.
Map<String, dynamic> planoRespondido([Map<String, dynamic> r = const {}]) => {
      'fim': true,
      'r': {
        'obj': 'energia', 'sexo': 'm', 'dia': 'sentado', 'treino': '2', 'mudou': 'nao', 'cond': ['pressao'], 'rem': ['sono', 'outro'], 'horarem': ['noite'],
        'quais': [{'n': 'Zolpidem', 'c': 'sono', 'f': 'as'}, {'n': 'diazepan', 'c': '', 'f': ''}, {'n': 'Remédio inventado', 'c': '', 'f': 'dia'}],
        'alerg': ['nada'], 'refs': ['almoco', 'lt', 'jantar'], 'bom': ['feijao'], 'marroz': 2, 'mfeijao': .5, 'mcarne': 'uma', 'ama': ['frango'], 'onde': 'marmita', ...r,
      },
    };

Map<String, dynamic> refeicao(String q, String t, Map<String, num> i, {String h = '12:00', String quem = 'eu'}) => {'q': q, 't': t, 'h': h, 'i': i, 'quem': quem};

Map<String, dynamic> exame(String data, Map<String, (num, num?, num?)> v) => {
      'data': data,
      'itens': {for (final e in v.entries) e.key: {'valor': e.value.$1, if (e.value.$2 != null) 'de': e.value.$2, if (e.value.$3 != null) 'ate': e.value.$3, 'unidade': 'x'}},
    };

final exameJunho = exame('2026-06-10', {'ferr': (18, 30, 300), 'glic': (5.8, null, 5.6), 'hemo': (13, 12, 16), 'pota': (5.6, 3.5, 5.1)});
final exameDezembro = exame('2026-12-10', {'ferr': (34, 30, 300), 'glic': (5.5, null, 5.6), 'hemo': (13.1, 12, 16), 'pota': (4.3, 3.5, 5.1)});

Map<String, dynamic> omelete({List<String> momentos = const ['cafe', 'almoco', 'lanche', 'jantar']}) => {
      'chave': 'rec-omelete', 'nome': 'Omelete da casa', 'ingredientes': '4 ovos\n1 xícara de legumes picados\nsal e orégano',
      'modo': 'Refogue os legumes.\nJunte os ovos.', 'momentos': momentos, 'serve': 2, 'minutos': 15, 'por': 'Bia', 'nota': 'Menos sal.', 'feita': 3,
    };

Future<ProviderContainer> abrirComida(WidgetTester t, ApiFalsa api,
        {AparelhoFalso? aparelho, List<Map<String, dynamic>> linhas = const [], double largura = 390, double texto = 1, int contas = 0, List<Override> mais = const []}) =>
    abrirJejum(t, api, linhas: linhas, largura: largura, texto: texto, tela: const AlimentacaoScreen(), mais: [
      aparelhoProvider.overrideWithValue(aparelho ?? AparelhoFalso()),
      contasDaSemanaProvider.overrideWithValue(contas),
      ...mais,
    ]);
