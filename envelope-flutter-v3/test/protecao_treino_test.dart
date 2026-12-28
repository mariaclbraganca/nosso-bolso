import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/core/cuidar/exercicio/movimentos.dart';
import 'package:nosso_bolso_v3/core/cuidar/exercicio/perfil_treino.dart';
import 'package:nosso_bolso_v3/core/cuidar/exercicio/protecao.dart';
import 'package:nosso_bolso_v3/core/providers/treino_provider.dart';
import 'package:nosso_bolso_v3/screens/cuidar/exercicios/navegacao.dart';
import 'apoio_fotos.dart';
import 'apoio_treino.dart';

String _agora() => '${DateTime.now().hour.toString().padLeft(2, '0')}:${DateTime.now().minute.toString().padLeft(2, '0')}';
ApiFalsa _api({List<String> dores = const ['ombros'], List<String> casa = const ['cad'], Map<String, dynamic> dia = const {}}) => ApiFalsa(
    p: treinando(entrevista: {'dores': dores, 'casa': casa}, ex: {'protege': dores}),
    d: [{'data': diaTexto(), 'chegada': {'como': 'bem', 'dor': <String>[]}, ...dia}]);

void main() {
  test('livre é o mesmo que o treino do app aceita, em qualquer situação', () {
    for (final saude in const [['nenhum'], ['pref'], ['cor']]) {
      for (final r in ['', ...regioes.keys]) {
        for (final casa in const [<String>[], ['cad']]) {
          for (final d in const [DiaTreino(), DiaTreino(horasSemComer: 15), DiaTreino(comeuHaPouco: true)]) {
            final p = PerfilTreino(respostas: {'saude': saude, 'dores': [if (r.isNotEmpty) r], 'casa': casa, 'medico_treino': true});
            for (final m in movimentos.keys) {
              expect(protecaoDe(m, p, d).livre, serve(m, p, d), reason: '$m $saude $r $casa');
            }
          }
        }
      }
    }
  });

  test('caso de saúde sem médico continua fechado, e cadeira não é dor', () {
    final alerta = PerfilTreino(respostas: const {'saude': ['cor'], 'casa': ['cad']});
    for (final m in movimentos.keys) {
      expect(protecaoDe(m, alerta, const DiaTreino()).cuidado, Cuidado.fechado);
    }
    final p = PerfilTreino(respostas: const {'saude': ['nenhum'], 'casa': ['chao']});
    expect(protecaoDe('inclina', p, const DiaTreino()).cuidado, Cuidado.cadeira);
  });

  Future<dynamic> grupo(WidgetTester t, ApiFalsa a, {double l = 390, double x = 1}) async {
    final c = await abrirTreino(t, a, largura: l, texto: x);
    await tocar(t, find.text('Aulas do Ultrax'));
    await tocar(t, find.text('Ficar mais forte'));
    return c;
  }

  testWidgets('"Não dói mais" libera na hora e abre a aula', (t) async {
    final a = _api(), c = await grupo(t, a);
    expect(find.textContaining('Hoje não'), findsNothing);
    await tocar(t, find.text('Flexão na parede'));
    await tocar(t, find.text('Não dói mais'));
    expect(c.read(meuTreinoProvider)!.perfil.dores, isEmpty);
    expect(c.read(telaTreinoProvider), TelaTreino.ultrax);
    await fechar(t);
  });

  testWidgets('tentar com cuidado abre a aula sem apagar a dor', (t) async {
    final c = await grupo(t, _api());
    await tocar(t, find.text('Flexão na parede'));
    await tocar(t, find.text('Tentar com cuidado'));
    expect(c.read(telaTreinoProvider), TelaTreino.ultrax);
    expect(c.read(meuTreinoProvider)!.perfil.dores, ['ombros']);
    await fechar(t);
  });

  testWidgets('sem cadeira: pergunta por ela, não fala em proteger', (t) async {
    final c = await grupo(t, _api(dores: const [], casa: const ['chao']));
    expect(find.text('Precisa de uma cadeira firme'), findsOneWidget);
    await tocar(t, find.text('Flexão inclinada'));
    await tocar(t, find.text('Tenho uma cadeira'));
    expect(c.read(meuTreinoProvider)!.perfil.temCadeira, isTrue);
    await fechar(t);
  });

  testWidgets('comeu há pouco: as aulas em vídeo continuam lá, com o aviso', (t) async {
    final c = await abrirTreino(t, _api(dores: const [], dia: {'refeicoes': [{'h': _agora(), 'i': {'fruta': 1}}]}));
    c.read(telaTreinoProvider.notifier).state = TelaTreino.aulas;
    await t.pump();
    expect(find.text(avisoComeu), findsOneWidget);
    expect(find.text('Assistir'), findsWidgets);
    await fechar(t);
  });

  testWidgets('das aulas dá para ir ao treino de hoje; quem já treinou não é chamado', (t) async {
    final c = await abrirTreino(t, _api());
    await tocar(t, find.text('Trilhas'));
    await tocar(t, find.text('Aulas do Ultrax'));
    await tocar(t, find.text('Fazer o treino de hoje').last);
    expect(find.text('Seu treino de hoje'), findsOneWidget);
    expect(c.read(telaTreinoProvider), TelaTreino.hoje);
    await fechar(t);
    await abrirTreino(t, _api(dia: {'treinos': [treinoFeito()]}));
    await tocar(t, find.text('Aulas do Ultrax'));
    expect(find.text('Fazer o treino de hoje'), findsNothing);
    await fechar(t);
  });

  for (final (l, x, n) in const [(390.0, 1.0, 'a'), (320.0, 1.5, 'b')]) {
    testWidgets('fotos $l', (t) async {
      if (pastaFotos.isNotEmpty) await t.runAsync(carregarLetras);
      Future<void> f(String q) async {
        expect(t.takeException(), isNull, reason: q);
        await foto(t, 'prot_$n$q');
      }

      final c = await abrirTreino(t, _api(dia: {'refeicoes': [{'h': _agora(), 'i': {'fruta': 1}}]}), largura: l, texto: x);
      await f('1');
      await tocar(t, find.text('Aulas do Ultrax'));
      await f('2');
      await tocar(t, find.text('Ficar mais forte'));
      await f('3');
      await tocar(t, find.text('Flexão na parede'));
      await f('4');
      await tocar(t, find.text('Escolher outro'));
      await tocar(t, find.byTooltip('Voltar').last);
      await tocar(t, find.byTooltip('Voltar').last);
      c.read(telaTreinoProvider.notifier).state = TelaTreino.aulas;
      await assentar(t);
      await f('5');
      await fechar(t);
    });
  }
}
