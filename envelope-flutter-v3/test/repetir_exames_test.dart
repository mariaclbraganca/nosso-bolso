import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/core/cuidar/anamnese.dart';
import 'package:nosso_bolso_v3/core/cuidar/comparar_exames.dart';
import 'package:nosso_bolso_v3/core/cuidar/exames.dart';
import 'package:nosso_bolso_v3/core/cuidar/repetir_exames.dart';
import 'package:nosso_bolso_v3/core/providers/casa_provider.dart';
import 'package:nosso_bolso_v3/core/providers/comida_provider.dart';
import 'package:nosso_bolso_v3/screens/cuidar/alimentacao/navegacao.dart';
import 'apoio_comida.dart';

void main() {
  const vitd = Resultado(40, de: 20), hemo = Resultado(14, de: 12, ate: 16);
  Exame ex(DateTime d, Map<String, Resultado> i) => Exame(d, i);
  PlanoDeExames plano(Map<String, Resultado> i, {DateTime? d, DateTime? agora, Map<String, dynamic> r = const {}, List<String> saude = const []}) {
    final eu = Anamnese(respostas: r, saude: saude);
    return PlanoDeExames(MeusExames([ex(d ?? DateTime(2026, 1, 10), i)], freio: eu.freio), eu, agora ?? DateTime(2026, 6));
  }

  test('a coleta mais nova não esconde os outros exames', () {
    final m = MeusExames([ex(DateTime(2026, 7), {'hemo': hemo}), ex(DateTime(2026, 1), {'vitd': vitd, 'hemo': const Resultado(11, de: 12, ate: 16)})]);
    expect(m.ultimo!.itens.keys, containsAll(['vitd', 'hemo']));
    expect(m.quando('vitd'), DateTime(2026, 1));
    expect(m.quando('hemo'), DateTime(2026, 7));
    expect(m.resumo, 'Entrou na referência: Hemoglobina.');
  });

  test('glicada: 3 anos, 1 ano ou médico, nos limites', () {
    Repetir de(double v) => plano({'glic': Resultado(v, ate: 5.6)}).todos.single;
    expect(de(5.6).quando, DateTime(2029, 1, 10));
    expect(de(5.7).quando, DateTime(2027, 1, 10));
    expect(de(6.4).quando, DateTime(2027, 1, 10));
    expect(de(6.5).tipo, Repete.medico);
  });

  test('colesterol: 1 ano acima da referência ou com risco, 3 anos no resto', () {
    expect(plano({'ldl': const Resultado(140, ate: 129)}).todos.single.quando, DateTime(2027, 1, 10));
    expect(plano({'ldl': const Resultado(100, ate: 129)}).todos.single.quando, DateTime(2029, 1, 10));
    expect(plano({'ldl': const Resultado(100, ate: 129)}, r: {'cond': ['pressao']}).todos.single.quando, DateTime(2027, 1, 10));
  });

  test('vitamina dentro da referência não ganha data inventada; abaixo, é do médico', () {
    expect(plano({'vitd': vitd}).semData.single.quando, isNull);
    final velha = plano({'vitd': vitd}, agora: DateTime(2027, 1, 10));
    expect(velha.semData, isEmpty);
    expect(velha.perguntar.single.quando, isNull);
    expect(velha.naHora, isEmpty);
    expect(plano({'vitd': const Resultado(12, de: 20)}).comMedico.single.porque, contains('3 a 6 meses'));
    expect(plano({'b12': const Resultado(500, de: 200)}, r: {'rem': ['metf']}).comMedico, hasLength(1));
  });

  test('doença, rim alterado ou menor de idade: nenhum prazo do app', () {
    const i = {'glic': Resultado(5.8, ate: 5.6), 'vitd': vitd};
    for (final p in [plano(i, saude: ['diab']), plano(i, r: {'idade': 15}), plano({...i, 'crea': const Resultado(3, de: .6, ate: 1.1)})]) {
      expect(p.todos.every((x) => x.tipo == Repete.medico), isTrue);
    }
  });

  test('avisa um mês antes, e fim de mês não pula', () {
    const i = {'glic': Resultado(5.8, ate: 5.6)};
    expect(plano(i, agora: DateTime(2026, 12, 10)).naHora, isEmpty);
    expect(plano(i, agora: DateTime(2026, 12, 11)).naHora, hasLength(1));
    expect(somaMeses(DateTime(2026, 8, 31), 6), DateTime(2027, 2, 28));
  });

  testWidgets('segundo laudo da mesma coleta soma; o que foi apagado sai', (t) async {
    final api = ApiFalsa(p: respondido())..casaTem = casaCheia()..exs = [exame('2026-06-10', {'ferr': (50, 30, 300), 'hemo': (13, 12, 16)})];
    final c = await abrirComida(t, api);
    await c.read(examesProvider.notifier).guardar(ex(DateTime(2026, 6, 10), {'vitd': vitd}), tirar: {'hemo'});
    expect(((api.ultima('exame') as Map)['itens'] as Map).keys, ['ferr', 'vitd']);
    expect(c.read(minhaComidaProvider)!.exames.lista, hasLength(1));
  });

  testWidgets('tela: histórico, próximo exame e o motivo', (t) async {
    final ano = DateTime.now().year;
    final api = ApiFalsa(p: respondido())
      ..casaTem = casaCheia()
      ..exs = [exame('${ano - 1}-01-10', {'glic': (5.8, null, 5.6), 'vitd': (40, 20, null)}), exame('${ano - 1}-06-10', {'hemo': (13, 12, 16)})];
    final c = await abrirComida(t, api);
    c.read(telaComidaProvider.notifier).state = TelaComida.exames;
    await assentar(t);
    expect(find.text('Vitamina D'), findsOneWidget);
    expect(find.text('10/01/${ano - 1}'), findsOneWidget);
    expect(find.text('Subir exame'), findsOneWidget);
    await tocar(t, find.text('Ver quando repetir cada um'));
    expect(find.text('Hemoglobina glicada: janeiro de $ano'), findsOneWidget);
    expect(find.text('Pergunte na consulta'), DateTime.now().isBefore(DateTime(ano, 1, 10)) ? findsNothing : findsOneWidget);
  });

  test('laudos diferentes: cada exame contra o anterior dele', () {
    final jan = DateTime(2026, 1), jul = DateTime(2026, 7), dez = DateTime(2026, 12);
    final m = MeusExames([ex(jan, {'vitd': vitd, 'hemo': const Resultado(13, de: 12, ate: 16)}), ex(jul, {'b12': const Resultado(300, de: 200)}), ex(dez, {'hemo': hemo, 'magn': const Resultado(2, de: 1.6)})]);
    final x = ColetaComparada(m, dez);
    expect(x.comparados, ['hemo']);
    expect(x.antes('hemo')!.$1, jan);
    expect(x.frase('hemo'), 'Subiu de 13 para 14.');
    expect(x.primeiros, ['magn']);
    expect(x.naoVieram, unorderedEquals(['vitd', 'b12']));
    // Subir um laudo antigo depois não passa na frente do mais novo.
    expect(ColetaComparada(m, jan).depois('hemo')!.$1, dez);
    expect(m.ultimo!.itens['hemo']!.valor, 14);
  });

  testWidgets('depois de guardar o segundo laudo, a comparação aparece', (t) async {
    final api = ApiFalsa(p: respondido())..casaTem = casaCheia()..exs = [exame('2026-01-10', {'hemo': (13, 12, 16), 'vitd': (40, 20, null)})];
    final c = await abrirComida(t, api);
    c.read(exameLidoProvider.notifier).state = ExameLido(DateTime(2026, 6, 10), const {'hemo': hemo});
    c.read(telaComidaProvider.notifier).state = TelaComida.exameConferir;
    await assentar(t);
    await tocar(t, find.text('Guardar'));
    await assentar(t);
    expect(find.text('Coleta de 10/06/2026'), findsOneWidget);
    expect(find.textContaining('Antes, em 10/01/2026: 13 g/dL'), findsOneWidget);
    expect(find.text('Não vieram neste laudo'), findsOneWidget);
    expect(find.text('Vitamina D: 40 ng/mL'), findsOneWidget);
  });
}
