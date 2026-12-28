import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/core/providers/fotos_passeio_provider.dart';
import 'package:nosso_bolso_v3/core/services/aparelho_cuidar.dart';
import 'package:nosso_bolso_v3/core/services/midia_treino.dart';
import 'package:nosso_bolso_v3/screens/cuidar/exercicios/aulas_ultrax.dart';
import 'package:nosso_bolso_v3/screens/cuidar/mural/desafios_tela.dart';
import 'package:nosso_bolso_v3/screens/cuidar/mural/foto_desafio.dart';
import 'package:nosso_bolso_v3/screens/cuidar/mural/fotos_passeio_tela.dart';
import 'package:nosso_bolso_v3/screens/cuidar/mural/mural_tela.dart';
import 'package:nosso_bolso_v3/screens/familia/da_casa.dart';
import 'apoio_fotos.dart';
import 'apoio_treino.dart';

final _jpg = base64Decode('/9j/4AAQSkZJRgABAQAAAQABAAD/2wBDAA0JCgsKCA0LCgsODg0PEyAVExISEyccHhcgLikxMC4pLSwzOko+MzZGNywtQFdBRkxOUlNSMj5aYVpQYEpRUk//2wBDAQ4ODhMREyYVFSZPNS01T09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT0//wAARCAA8AGADASIAAhEBAxEB/8QAHwAAAQUBAQEBAQEAAAAAAAAAAAECAwQFBgcICQoL/8QAtRAAAgEDAwIEAwUFBAQAAAF9AQIDAAQRBRIhMUEGE1FhByJxFDKBkaEII0KxwRVS0fAkM2JyggkKFhcYGRolJicoKSo0NTY3ODk6Q0RFRkdISUpTVFVWV1hZWmNkZWZnaGlqc3R1dnd4eXqDhIWGh4iJipKTlJWWl5iZmqKjpKWmp6ipqrKztLW2t7i5usLDxMXGx8jJytLT1NXW19jZ2uHi4+Tl5ufo6erx8vP09fb3+Pn6/8QAHwEAAwEBAQEBAQEBAQAAAAAAAAECAwQFBgcICQoL/8QAtREAAgECBAQDBAcFBAQAAQJ3AAECAxEEBSExBhJBUQdhcRMiMoEIFEKRobHBCSMzUvAVYnLRChYkNOEl8RcYGRomJygpKjU2Nzg5OkNERUZHSElKU1RVVldYWVpjZGVmZ2hpanN0dXZ3eHl6goOEhYaHiImKkpOUlZaXmJmaoqOkpaanqKmqsrO0tba3uLm6wsPExcbHyMnK0tPU1dbX2Nna4uPk5ebn6Onq8vP09fb3+Pn6/9oADAMBAAIRAxEAPwDWzRmo80Zrr5jgSJc0u6os0u6lzFJEu6jNR7qM0cxaRLmlzUWaXNLmKSJN1LuqLNLupcxSRLmlzUWaXNLmKSKeaM1HmjNTzGKiS5pd1RZpc0uYtRJc0ZqPNGaOYpRJc0uaizS5pcxSiSZpd1RZpc0uYpRJc0uaizS7qXMWolDzfb9aPO/2f1qOkNYc8jh5mSef/s/rR9o/2f1qKkNPmY+dk32n/Y/Wj7V/sfrUFJRzMrnkWPtf+x+tH2z/AGP1qtSU7sfPItfbf+mf/j1H27/pn/49VSkouUqki59v/wCmf/j1J/aH/TL/AMe/+tVM0lMftJdy3SGlpDWRzCUhpaQ0xiUlLSUxiUlLSUyhKSlpKYxDSUppKYz/2Q==');

/// Guarda na memória: nem disco, nem Google.
class _Fotos extends FotosPasseio {
  _Fotos({this.erro, this.inicio = const []});
  final String? erro;
  final List<FotoPasseio> inicio;
  static int guardadas = 0;
  static String ultimoTipo = '';
  @override
  Future<EstadoFotos> build() async => (fotos: inicio, drive: false, pasta: '', ofertar: false);
  @override
  Future<String> guardar(foto, {String tipo = ''}) async {
    await future;
    ultimoTipo = tipo;
    state = AsyncData((fotos: inicio, drive: false, pasta: '', ofertar: true));
    return 'f${guardadas++}';
  }

  @override
  Future<void> agoraNao() async => state = AsyncData((fotos: inicio, drive: false, pasta: '', ofertar: false));
  @override
  Future<String?> ligar(bool sim) async {
    if (erro == null) state = AsyncData((fotos: inicio, drive: sim, pasta: 'abc', ofertar: false));
    return erro;
  }

  @override
  Future<String?> mandarPendentes() async => null;
}

Future<void> _tela(WidgetTester t, ApiFalsa a, Widget tela, {_Fotos? fotos, double largura = 390, double texto = 1}) async {
  a.fotoTem = _jpg;
  await abrirJejum(t, a, tela: tela, largura: largura, texto: texto, mais: [
    midiaTreinoProvider.overrideWithValue(MidiaFalsa()), aparelhoProvider.overrideWithValue(AparelhoFalso()..fotoLimpa = _jpg),
    fotosPasseioProvider.overrideWith(() => fotos ?? _Fotos()),
  ]);
  await assentar(t);
}

Map<String, dynamic> _post(String k, {bool meu = false, bool foto = true, int? carinho}) => {
      'chave': k, 'nome': meu ? 'Teste' : 'Bia', 'desafio': 'chegada', 'texto': 'Cheguei no lago!', 'foto': foto, 'em': DateTime.now().toUtc().toIso8601String(), 'meu': meu, 'carinho': carinho,
      'carinhos': meu ? [{'nome': 'Caio', 'f': 1}] : <dynamic>[],
    };

void main() {
  testWidgets('foto do lugar: guarda, escolhe frase e vai ao mural só com o combinado', (t) async {
    final a = ApiFalsa(p: treinando(ex: {'desafio': 'chegada'}));
    await _tela(t, a, const DesafiosTela());
    await tocar(t, find.text('Cheguei! Tirar a foto'));
    _Fotos.guardadas = 0;
    await tocar(t, find.text('Abrir a câmera'));
    expect(_Fotos.guardadas, 1);
    await tocar(t, find.text('Usar esta foto'));
    await tocar(t, find.text('Pôr no mural da família'));
    expect(a.nomes, isNot(contains('mural'))); // falta a frase
    await tocar(t, find.text('Que dia bonito!'));
    await t.pump(const Duration(seconds: 7));
    await assentar(t);
    await tocar(t, find.text('Pôr no mural da família'));
    final (_, p) = a.ultima('mural') as (String, Map);
    expect(p.keys.toSet(), {'desafio', 'texto', 'foto'});
    expect(find.text('Mural da família'), findsWidgets);
    expect(((a.ultima('perfil') as Map)['exercicios'] as Map)['desafios_ok'], ['chegada']);
    await tocar(t, find.text('Desfazer'));
    expect(a.nomes, contains('tirarDoMural'));
    await fechar(t);
  });

  testWidgets('guardar só para mim: nada sai', (t) async {
    final a = ApiFalsa(p: treinando(ex: {'desafio': 'junto'}));
    await _tela(t, a, const DesafiosTela());
    await tocar(t, find.text('Consegui'));
    await tocar(t, find.text('Guardar só para mim'));
    expect(a.nomes, isNot(contains('mural')));
    expect(((a.ultima('perfil') as Map)['exercicios'] as Map)['desafio'], '');
    await fechar(t);
  });

  testWidgets('mural: carinho sem contagem; o meu eu tiro, e pergunta antes', (t) async {
    final a = ApiFalsa(p: treinando())..muralTem = [_post('a'), _post('b', meu: true)];
    await _tela(t, a, const MuralTela());
    await tocar(t, find.text('Orgulho de você'));
    expect(a.ultima('carinho'), ('a', 1));
    expect(find.text('Caio: Orgulho de você'), findsOneWidget);
    await t.pump(const Duration(seconds: 7));
    await assentar(t);
    await tocar(t, find.text('Tirar do mural'));
    expect(a.nomes, isNot(contains('tirarDoMural')));
    await tocar(t, find.text('Tirar'));
    expect(a.ultima('tirarDoMural'), 'b');
    await fechar(t);
  });

  testWidgets('convite: manda para quem escolheu; quem recebe topa ou não', (t) async {
    final a = ApiFalsa(p: treinando());
    await _tela(t, a, const ConvidarTela());
    await tocar(t, find.text('Um lugar novo'));
    await tocar(t, find.text('Bia'));
    await tocar(t, find.text('Enviar o convite'));
    final (tipo, para, dados) = a.ultima('recado') as (String, List<String>?, Map);
    expect([tipo, para, dados['d']], ['desafio', ['u2'], 'novo']);
    await fechar(t);
    final b = ApiFalsa(p: treinando())
      ..muralTem = [_post('z')]
      ..recadosTem = {'eu': '', 'estados': [], 'moradores': [], 'recados': [{'id': 'r', 'tipo': 'desafio', 'nome': 'Bia', 'dados': {'d': 'verde'}}]};
    await _tela(t, b, const Scaffold(body: SingleChildScrollView(child: DaCasaAgora())));
    expect(find.text('Bia pôs no mural'), findsOneWidget);
    await tocar(t, find.text('Topo'));
    expect(((b.ultima('perfil') as Map)['exercicios'] as Map)['desafio'], 'verde');
    expect(b.nomes, contains('visto'));
    await fechar(t);
  });

  testWidgets('depois da foto oferece o Drive: sim liga, agora não some, erro deixa tentar', (t) async {
    if (pastaFotos.isNotEmpty) await t.runAsync(carregarLetras);
    const sim = 'Sim, guardar no Google Drive';
    for (final (botao, erro, fica) in [(sim, null, false), ('Agora não', null, false), (sim, 'Sem internet agora.', true)]) {
      await _tela(t, ApiFalsa(p: treinando()), const FotoDesafio('chegada'), fotos: _Fotos(erro: erro));
      expect(find.text(sim), findsNothing);
      await tocar(t, find.text('Abrir a câmera'));
      await foto(t, 'd_oferta');
      await tocar(t, find.text(botao));
      expect(find.text(sim), fica ? findsOneWidget : findsNothing);
      expect(find.textContaining(erro ?? (botao == sim ? 'Ligado' : 'ligar depois')), findsOneWidget);
      expect(find.text('Usar esta foto'), findsOneWidget);
      await fechar(t);
    }
  });

  testWidgets('a foto leva o exercício: o que está andando ou o último de hoje', (t) async {
    final hoje = diaTexto(0), bike = {'andando': {'de': DateTime.now().toIso8601String(), 'min': 10, 'bike': true}};
    final feitos = [{'data': hoje, 'treinos': [treinoFeito(p: 'yoga'), treinoFeito(p: 'corda'), treinoFeito(p: 'respirar')]}];
    for (final (tipo, a) in [('', ApiFalsa(p: treinando())), ('corda', ApiFalsa(p: treinando(), d: feitos)), ('bicicleta', ApiFalsa(p: treinando(ex: bike), d: feitos))]) {
      await _tela(t, a, const FotoDesafio('chegada'));
      await tocar(t, find.text('Abrir a câmera'));
      expect(_Fotos.ultimoTipo, tipo);
      await fechar(t);
    }
  });

  testWidgets('Exercícios leva direto às fotos', (t) async {
    await _tela(t, ApiFalsa(p: treinando()), const Scaffold(body: SingleChildScrollView(child: DesafiosEMural())));
    await foto(t, 'd_botoes');
    await tocar(t, find.text('Fotos dos passeios'));
    expect(find.text('Guardar no meu Google Drive'), findsOneWidget);
    await fechar(t);
  });

  testWidgets('Drive recusado: diz o que houve e a chave volta', (t) async {
    await _tela(t, ApiFalsa(p: treinando()), const FotosPasseioTela(), fotos: _Fotos(erro: 'Sem a permissão, a foto fica neste celular.'));
    await tocar(t, find.text('Guardar no meu Google Drive'));
    expect(find.textContaining('Sem a permissão'), findsOneWidget);
    expect(find.textContaining('Desligado:'), findsOneWidget);
    await fechar(t);
  });

  for (final (l, x, n) in const [(390.0, 1.0, 'n'), (320.0, 1.6, 'g')]) {
    testWidgets('cabe em $l', (t) async {
      if (pastaFotos.isNotEmpty) await t.runAsync(carregarLetras);
      final arq = File('${Directory.systemTemp.path}/mural_teste.jpg')..writeAsBytesSync(_jpg);
      Future<void> ver(String nome, ApiFalsa a, Widget tela, {_Fotos? fotos, Future<void> Function()? antes}) async {
        await _tela(t, a, tela, fotos: fotos, largura: l, texto: x);
        if (antes != null) await antes();
        if (pastaFotos.isNotEmpty) t.view.physicalSize = Size(l, x > 1 ? 3400 : 1700);
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 150)));
        await assentar(t);
        expect(t.takeException(), isNull, reason: nome);
        await foto(t, 'mur_${n}_$nome');
        await t.pumpWidget(const SizedBox());
      }

      await ver('desafios', ApiFalsa(p: treinando(ex: {'desafio': 'tres', 'desafio_em': diaTexto(0), 'desafios_ok': ['novo']}), d: [{'data': diaTexto(0), 'treinos': [treinoFeito()]}]), const DesafiosTela());
      await ver('foto', ApiFalsa(p: treinando()), const FotoDesafio('chegada'), antes: () => tocar(t, find.text('Abrir a câmera')));
      await ver('postar', ApiFalsa(p: treinando()), PostarTela('chegada', foto: _jpg), antes: () => tocar(t, find.text('Escrever a minha')));
      await ver('mural', ApiFalsa(p: treinando())..muralTem = [_post('a', carinho: 2), _post('b', meu: true)], const MuralTela());
      await ver('fotos', ApiFalsa(p: treinando()), const FotosPasseioTela(), fotos: _Fotos(inicio: [(caminho: arq.path, noDrive: true), (caminho: arq.path, noDrive: false)]), antes: () => tocar(t, find.text('Guardar no meu Google Drive')));
      await t.pump(const Duration(seconds: 7));
    });
  }
}
