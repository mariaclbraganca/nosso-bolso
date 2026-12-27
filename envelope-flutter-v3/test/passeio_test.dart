import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/core/cuidar/exercicio/caminhada.dart';
import 'package:nosso_bolso_v3/core/services/caminho_service.dart';
import 'package:nosso_bolso_v3/screens/cuidar/exercicios/caminhada_tela.dart';
import 'package:nosso_bolso_v3/screens/cuidar/exercicios/passeio_mes.dart';
import 'package:nosso_bolso_v3/screens/familia/da_casa.dart';
import 'package:nosso_bolso_v3/core/services/midia_treino.dart';
import 'apoio_fotos.dart';
import 'apoio_treino.dart';

class _Celular extends CaminhoCelular {
  _Celular({this.resposta = 'sim', this.texto = ''});
  final String resposta;
  String texto;
  final feito = <String>[];
  @override
  Future<String> pedir() async => resposta;
  @override
  Future<bool> marcar({bool novo = false}) async {
    feito.add(novo ? 'novo' : 'segue');
    return true;
  }

  @override
  Future<void> parar() async => feito.add('parar');
  @override
  Future<String> ler() async => texto;
  @override
  Future<void> apagar() async {
    feito.add('apagar');
    texto = '';
  }
}

/// Uma linha reta para o norte: 1 ponto a cada 5 s, [passo] metros por ponto.
String _reta(int n, {double passo = 20, double lat0 = 10, int t0 = 0}) => [for (var i = 0; i < n; i++) '${(t0 + i * 5) * 1000},${lat0 + i * passo / 111195},20.0'].join('\n');

Map<String, dynamic> _andou(int segundos, {int min = 10, bool bike = false, bool marca = false, List<String> quem = const []}) =>
    Caminhada(de: DateTime.now().subtract(Duration(seconds: segundos)), minutos: min, bike: bike, marca: marca, quem: quem).json;

Future<void> _tela(WidgetTester t, ApiFalsa a, Widget tela, {_Celular? cel, double largura = 390, double texto = 1}) async {
  await abrirJejum(t, a, tela: tela, largura: largura, texto: texto, mais: [midiaTreinoProvider.overrideWithValue(MidiaFalsa()), caminhoCelularProvider.overrideWithValue(cel ?? _Celular())]);
  await assentar(t);
}

void main() {
  testWidgets('em família: escolhe quem vai; no fim manda só para eles', (t) async {
    final a = ApiFalsa(p: treinando());
    await _tela(t, a, const CaminhadaTela(bike: true));
    await tocar(t, find.text('Em família'));
    await tocar(t, find.text('Caio')); // não vai
    await tocar(t, find.text('Começar a pedalar'));
    expect(((a.ultima('perfil') as Map)['exercicios'] as Map)['andando']['quem'], ['u2']);
    await t.pumpWidget(const SizedBox());
    final b = ApiFalsa(p: treinando(ex: {'andando': _andou(700, bike: true, quem: ['u2'])}));
    await _tela(t, b, const CaminhadaTela());
    expect(find.text('Passeio em família'), findsOneWidget);
    final (tipo, para, dados) = b.ultima('recado') as (String, List<String>?, Map);
    expect([tipo, para, dados['min'], dados['bike']], ['passeio', ['u2'], 10, true]);
    expect(((b.ultima('perfil') as Map)['exercicios'] as Map)['mandar'], isEmpty);
    await fechar(t);
  });

  testWidgets('só eu: nada sai para a casa', (t) async {
    final a = ApiFalsa(p: treinando(ex: {'andando': _andou(700)}));
    await _tela(t, a, const CaminhadaTela());
    expect(find.text('Caminhada terminada'), findsOneWidget);
    expect(a.nomes, isNot(contains('recado')));
    await fechar(t);
  });

  testWidgets('recebeu: entra no meu dia uma vez, e dá para dizer que não fui', (t) async {
    final a = ApiFalsa(p: treinando())
      ..recadosTem = {'eu': '', 'estados': [{'nome': 'Caio', 'estado': 'trabalho'}], 'moradores': [], 'recados': [{'id': 'r1', 'tipo': 'passeio', 'nome': 'Bia', 'dados': {'id': 'p9', 'min': 30, 'bike': false, 'dia': diaTexto(0)}}, {'id': 'r2', 'tipo': 'almoco', 'nome': 'Caio', 'dados': {}}]};
    await _tela(t, a, const Scaffold(body: SingleChildScrollView(child: DaCasaAgora())));
    expect(find.textContaining('30 minutos de caminhada'), findsOneWidget);
    expect((a.ultima('dia') as (String, Map)).$2['treinos'], hasLength(1));
    expect(a.nomes.where((n) => n == 'visto').length, 1);
    expect(find.text('Trabalhando agora'), findsOneWidget);
    expect(find.text('Caio não vai fazer o almoço hoje'), findsOneWidget);
    await tocar(t, find.text('Eu não fui'));
    expect((a.ultima('dia') as (String, Map)).$2['treinos'], isEmpty);
    await tocar(t, find.text('Desfazer'));
    expect((a.ultima('dia') as (String, Map)).$2['treinos'], hasLength(1));
    await tocar(t, find.text('Certo'));
    expect(find.textContaining('30 minutos de caminhada'), findsNothing);
    await fechar(t);
  });

  testWidgets('caminho: sem permissão segue pelo tempo; com ela marca, pausa e apaga', (t) async {
    final nao = _Celular(resposta: 'nao');
    await _tela(t, ApiFalsa(p: treinando()), const CaminhadaTela(), cel: nao);
    await tocar(t, find.text('Marcar o caminho'));
    expect(find.textContaining('Desligado'), findsOneWidget);
    await tocar(t, find.text('Começar a caminhar'));
    expect(nao.feito, isEmpty);
    await t.pump(const Duration(seconds: 7));
    await t.pumpWidget(const SizedBox());
    final sim = _Celular(texto: _reta(101, passo: 6));
    await _tela(t, ApiFalsa(p: treinando()), const CaminhadaTela(), cel: sim);
    await tocar(t, find.text('Marcar o caminho'));
    await tocar(t, find.text('Começar a caminhar'));
    expect(find.text('600 metros até agora'), findsOneWidget);
    await tocar(t, find.text('Pausar'));
    await tocar(t, find.text('Continuar'));
    expect(sim.feito, ['novo', 'parar', 'segue']);
    await t.pumpWidget(const SizedBox());
    await _tela(t, ApiFalsa(p: treinando(ex: {'andando': _andou(700, marca: true)})), const CaminhadaTela(), cel: sim);
    expect(find.text('600 metros'), findsOneWidget);
    await tocar(t, find.text('Apagar só o caminho'));
    expect(find.text('600 metros'), findsNothing);
    await fechar(t);
  });

  for (final (l, x, n) in const [(390.0, 1.0, 'n'), (320.0, 1.6, 'g')]) {
    testWidgets('cabe em $l', (t) async {
      if (pastaFotos.isNotEmpty) await t.runAsync(carregarLetras);
      Future<void> ver(String nome, ApiFalsa a, Widget tela, [Future<void> Function()? antes]) async {
        await _tela(t, a, tela, cel: _Celular(texto: _reta(101)), largura: l, texto: x);
        if (antes != null) await antes();
        if (pastaFotos.isNotEmpty) t.view.physicalSize = Size(l, x > 1 ? 3400 : 1900);
        await assentar(t);
        expect(t.takeException(), isNull, reason: nome);
        await foto(t, 'pas_${n}_$nome');
        await t.pumpWidget(const SizedBox());
      }

      await ver('antes', ApiFalsa(p: treinando(ex: {'lugares': ['Parque', 'Feira']})), const CaminhadaTela(bike: true), () async {
        await tocar(t, find.text('Ir a um lugar'));
        await tocar(t, find.text('Em família'));
      });
      await ver('durante', ApiFalsa(p: treinando(ex: {'andando': _andou(130, bike: true, marca: true)})), const CaminhadaTela());
      await ver('fim', ApiFalsa(p: treinando(ex: {'andando': _andou(700, bike: true, marca: true, quem: ['u2'])})), const CaminhadaTela());
      await ver('mes', ApiFalsa(p: treinando(), d: [{'data': diaTexto(0), 'treinos': [for (var i = 0; i < 11; i++) {'p': 'bicicleta', 't': 'Bicicleta', 'min': 20, 'como': 'leve', 'lugar': 'Parque', if (i == 2) 'de': 'Bia', 'id': 'x$i'}]}]), const PasseiosDoMes());
      await ver('casa', ApiFalsa(p: treinando())..recadosTem = {'eu': '', 'estados': [{'nome': 'Caio', 'estado': 'descanso'}], 'moradores': [], 'recados': [{'id': 'r1', 'tipo': 'passeio', 'nome': 'Bia', 'dados': {'id': 'p9', 'min': 30, 'bike': true, 'dia': diaTexto(0)}}, for (final (i, k) in ['ajuda', 'almoco', 'cachorros'].indexed) {'id': 'k$i', 'tipo': k, 'nome': 'Caio', 'dados': {}}]},
          const Scaffold(body: SingleChildScrollView(padding: EdgeInsets.all(20), child: DaCasaAgora())));
      await t.pump(const Duration(seconds: 7));
    });
  }
}
