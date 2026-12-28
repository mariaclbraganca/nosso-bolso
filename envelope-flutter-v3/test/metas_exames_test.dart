import 'package:flutter/widgets.dart' show EditableText;
import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/core/cuidar/anamnese.dart';
import 'package:nosso_bolso_v3/core/cuidar/exames.dart';
import 'package:nosso_bolso_v3/core/cuidar/metas_exames.dart';
import 'package:nosso_bolso_v3/core/providers/comida_provider.dart';
import 'package:nosso_bolso_v3/screens/cuidar/alimentacao/navegacao.dart';
import 'apoio_comida.dart';

void main() {
  MetasExames de(double v, {Map? metas, double? ate = 900, Map<String, dynamic> r = const {}, List<String> saude = const []}) {
    final eu = Anamnese(respostas: r, saude: saude);
    return MetasExames(MeusExames([Exame(DateTime(2026), {'b12': Resultado(v, de: 200, ate: ate)})], freio: eu.freio), eu, metas ?? {'b12': {'de': 400, 'ate': 700}});
  }

  test('diz quanto falta, nos limites', () {
    expect(de(350).frase('b12'), 'Faltam 50 pg/mL para a sua meta.');
    expect(de(400).lugar('b12'), Lugar.dentro);
    expect(de(700).lugar('b12'), Lugar.dentro);
    expect(de(720).frase('b12'), startsWith('Passou 20 pg/mL'));
    expect(de(350, metas: {}).lugar('b12'), Lugar.semExame);
  });

  test('sem teto nos estudos, vale o do laudo', () {
    expect(de(950, metas: {'b12': {'de': 400}}).lugar('b12'), Lugar.acima);
    expect(de(950, metas: {'b12': {'de': 400}}, ate: null).lugar('b12'), Lugar.dentro);
  });

  test('vitamina D acima de 50 só com o médico, e nunca acima de 100', () {
    expect(erroDaMeta('vitd', 40, 50), isNull);
    expect(erroDaMeta('vitd', 60, 70), contains('definida pelo médico'));
    expect(erroDaMeta('vitd', 60, 70, medico: true), isNull);
    expect(erroDaMeta('vitd', 90, 120, medico: true), isNotNull);
    expect(erroDaMeta('b12', 600, 800), isNull);
    expect(erroDaMeta('b12', 700, 400), isNotNull);
    expect(erroDaMeta('b12', null, 400), isNotNull);
  });

  test('a faixa dos estudos cabe nos próprios limites', () {
    for (final e in estudosDeMeta.entries) {
      if (e.value.ate != null) expect(erroDaMeta(e.key, e.value.de, e.value.ate), isNull, reason: e.key);
      expect(marcadores.containsKey(e.key), isTrue);
    }
  });

  test('doença em acompanhamento ou menor de idade: sem meta do app', () {
    expect(de(350).pode, isTrue);
    expect(de(350, saude: ['rim']).pode, isFalse);
    expect(de(350, r: {'idade': 15}).pode, isFalse);
  });

  test('a folha leva o número, a meta, a fonte e o limite do estudo', () {
    final (nome, texto) = de(350).paraConsulta.single;
    expect(nome, 'Vitamina B12');
    for (final t in ['350 pg/mL', 'Laudo: 200 a 900', 'Minha meta: 400 a 700', 'Nutrients, 2020', 'não mediu desempenho']) {
      expect(texto, contains(t));
    }
    expect(de(500).paraConsulta, isEmpty);
  });

  testWidgets('usar a dos estudos e depois escolher outra', (t) async {
    final c = await abrirComida(t, ApiFalsa(p: respondido(comida: {'evita': ['leite']}))..casaTem = casaCheia()..exs = [exame('2026-06-10', {'b12': (350, 200, 900)})]);
    c.read(telaComidaProvider.notifier).state = TelaComida.exames;
    await assentar(t);
    await tocar(t, find.text('Escolher minhas metas'));
    await tocar(t, find.text('Escolher a meta').first);
    await tocar(t, find.text('Usar esta meta'));
    await assentar(t);
    expect(c.read(minhaComidaProvider)!.metas.metas['b12']!.ate, 700);
    expect(find.text('Faltam 50 pg/mL para a sua meta.'), findsOneWidget);
    await tocar(t, find.text('Escolher outros números'));
    await t.enterText(find.byType(EditableText).at(0), '600');
    await t.enterText(find.byType(EditableText).at(1), '800');
    await tocar(t, find.text('Guardar'));
    await assentar(t);
    final m = c.read(minhaComidaProvider)!.metas.metas['b12']!;
    expect((m.de, m.ate, m.minha, m.medico), (600, 800, true, false));
    expect(find.textContaining('não viu ganho'), findsOneWidget);
  });
}
