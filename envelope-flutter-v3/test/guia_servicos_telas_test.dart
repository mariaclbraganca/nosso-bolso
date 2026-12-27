import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:nosso_bolso_v3/core/providers/guia_provider.dart';
import 'package:nosso_bolso_v3/core/providers/relogio_provider.dart';
import 'package:nosso_bolso_v3/core/providers/seu_dia_provider.dart' show contasDoMesTodasProvider;
import 'package:nosso_bolso_v3/screens/guia/ajustes_guia.dart';
import 'package:nosso_bolso_v3/screens/guia/dia_inteiro.dart';
import 'package:nosso_bolso_v3/screens/guia/guia_tela.dart';
import 'package:nosso_bolso_v3/screens/guia/servicos/acordar_tela.dart';
import 'package:nosso_bolso_v3/screens/guia/servicos/cliente_tela.dart';
import 'package:nosso_bolso_v3/screens/guia/servicos/familia_ve.dart';
import 'package:nosso_bolso_v3/screens/guia/servicos/fotos_tela.dart';
import 'package:nosso_bolso_v3/screens/guia/servicos/metas_tela.dart';
import 'package:nosso_bolso_v3/screens/guia/servicos/montar_servicos.dart';
import 'package:nosso_bolso_v3/screens/guia/servicos/mudou_dia.dart';
import 'package:nosso_bolso_v3/screens/guia/servicos/servicos_tela.dart';
import 'apoio_comida.dart';
import 'apoio_fotos.dart';
import 'apoio_treino.dart' show treinando;

const _rotina = {
  'pronta': true, 'fora': false, 'servicos': true, 'trabalhos': ['foto', 'fora', 'venda'], 'vende': 'doces', 'aula_dias': [1, 2, 3, 4, 5], 'cachorros': true, 'almoco': 'semana',
  'metas_ano': ['cliente'], 'horas': {'acorda': 480, 'deita': 1470},
};
Map<String, dynamic> _pessoa([Map<String, dynamic>? r]) => {
      ...respondido(an: {'peso': 75}), ...treinando(), 'rotina': r ?? _rotina,
      'plano': planoRespondido({'cond': ['nada'], 'rem': ['nada'], 'quais': null, 'refs': ['cafe', 'almoco', 'lt', 'jantar']}),
    };
Future<(ProviderContainer, ApiFalsa)> _abrir(WidgetTester t, {int min = 486, Map<String, dynamic>? p, Map<String, dynamic>? guia, Widget tela = const GuiaTela(), double largura = 390, double texto = 1}) async {
  final a = ApiFalsa(p: p ?? _pessoa(), d: [if (guia != null) {'data': '2030-05-20', 'guia': guia}])..casaTem = casaCheia();
  final c = await abrirJejum(t, a, tela: tela, largura: largura, texto: texto, mais: [
    relogioProvider.overrideWith((_) => DateTime(2030, 5, 20, 0, min)),
    contasDoMesTodasProvider.overrideWithValue(const []),
  ]);
  await assentar(t);
  return (c, a);
}
EstadoGuia _e(ProviderContainer c) => c.read(guiaProvider)!;
Map _rot(ApiFalsa a) => (a.ultima('perfil') as Map)['rotina'] as Map;

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));

  testWidgets('como vai ser hoje: um toque monta o dia', (t) async {
    final (c, _) = await _abrir(t, guia: {'fim': {'bom': 'fez'}});
    expect(_e(c).agora?.chave, 'como');
    expect(find.text('Fiz'), findsNothing);
    await tocar(t, find.text('Vender doces'));
    expect(_e(c).d.servico, 'venda');
    expect(_e(c).passos.map((p) => p.chave), containsAll(['venda', 'aula']));
    await tocar(t, find.text('Desfazer'));
    expect(_e(c).d.servico, '');
    await t.pump(const Duration(seconds: 7));
  });

  testWidgets('me chamaram agora: tipo, hora, o que muda e recado só se a pessoa quiser', (t) async {
    final (c, a) = await _abrir(t, guia: {'servico': 'livre'});
    await tocar(t, find.text('Me chamaram agora'));
    await tocar(t, find.text('Trabalho de foto'));
    await tocar(t, find.text('De manhã'));
    expect(find.text('Você não vai fazer o almoço hoje'), findsOneWidget);
    expect(a.nomes, isNot(contains('recado')));
    await tocar(t, find.text('Avisar a família sobre o almoço'));
    expect((a.ultima('recado') as (String, List<String>?, Map)).$1, 'almoco');
    await t.pump(const Duration(seconds: 7));
    await assentar(t);
    await tocar(t, find.text('Pronto. Mostrar o meu dia'));
    expect(_e(c).passos.any((p) => p.chave == 'servico' && p.inicio == 540), isTrue);
    expect(find.text('Me chamaram agora'), findsOneWidget);
    await t.pump(const Duration(seconds: 7));
  });

  testWidgets('não consigo começar vira 5 minutos', (t) async {
    final (c, _) = await _abrir(t, min: 555, guia: {'servico': 'livre', 'fim': {'cafe': 'fez', 'dog1': 'fez', 'bom': 'fez'}});
    expect(_e(c).agora?.chave, 'estuda');
    await tocar(t, find.text('Não consigo começar'));
    expect(find.text('Só 5 minutos. Depois você decide se continua.'), findsOneWidget);
    expect(find.text('5 minutos'), findsOneWidget);
    await t.pump(const Duration(seconds: 7));
  });

  testWidgets('fotos: anota, desfaz e soma para hoje', (t) async {
    final (_, a) = await _abrir(t, tela: const FotosTela(), p: _pessoa({..._rotina, 'fotos': [{'id': 'a', 'nome': 'Exemplo', 'total': 400, 'feitas': 120, 'entrega': '2030-05-24'}]}));
    expect(find.textContaining('Hoje bastam 70 fotos'), findsOneWidget);
    await tocar(t, find.text('+ 50'));
    expect(((_rot(a)['fotos'] as List).single as Map)['feitas'], 170);
    await tocar(t, find.text('Desfazer'));
    expect(((_rot(a)['fotos'] as List).single as Map)['feitas'], 120);
    await t.pump(const Duration(seconds: 7));
  });

  testWidgets('fotos: trabalho novo com prazo', (t) async {
    final (_, a) = await _abrir(t, tela: const FotosTela());
    await tocar(t, find.text('Pôr um trabalho novo'));
    await tocar(t, find.text('Guardar'));
    expect(find.textContaining('Diga quantas fotos'), findsOneWidget);
    await t.enterText(find.byType(TextField).last, '200');
    await tocar(t, find.text('Em 5 dias'));
    await tocar(t, find.text('Guardar'));
    expect(((_rot(a)['fotos'] as List).single as Map)['total'], 200);
    await t.pump(const Duration(seconds: 7));
  });

  testWidgets('acordar 15 minutos mais cedo e metas até três', (t) async {
    final (c, a) = await _abrir(t, tela: const AcordarTela());
    await tocar(t, find.text('Consegui nesta semana'));
    expect(_e(c).r.hora('acorda'), 465);
    expect(_rot(a)['acorda_ini'], 480);
    await tocar(t, find.text('Dormi tarde hoje'));
    expect(_e(c).passos.any((p) => p.chave == 'soneca'), isTrue);
    await t.pump(const Duration(seconds: 7));
    await t.pumpWidget(const SizedBox());
    final (c2, _) = await _abrir(t, tela: const MetasTela());
    for (final m in ['Outro idioma', 'Notas excelentes', 'Tocar um instrumento']) {
      await tocar(t, find.text(m));
    }
    expect(_e(c2).r.metas.length, 3);
    await tocar(t, find.text('Fechei mais um'));
    expect(_e(c2).r.clientesDaSemana(DateTime(2030, 5, 20)), 1);
    await t.pump(const Duration(seconds: 7));
  });

  testWidgets('a família vê só o que a pessoa toca', (t) async {
    final (_, a) = await _abrir(t, tela: const FamiliaVe());
    expect(find.text('Nada aparece agora.'), findsOneWidget);
    await tocar(t, find.text('Estou trabalhando'));
    expect(a.ultima('estado'), 'trabalho');
    expect(a.nomes, isNot(contains('recado')));
    expect(find.text('Trabalhando agora'), findsOneWidget);
    await tocar(t, find.text('Estou trabalhando'));
    expect(a.ultima('estado'), '');
    await t.pump(const Duration(seconds: 7));
  });

  testWidgets('montar: quatro partes e o guia começa', (t) async {
    final (c, _) = await _abrir(t, p: {..._pessoa()}..remove('rotina'));
    await tocar(t, find.text('Cada dia é diferente'));
    await tocar(t, find.text('Vendas'));
    await t.enterText(find.byType(TextField), 'Doces');
    await tocar(t, find.text('Continuar: aula'));
    await tocar(t, find.text('Seg'));
    await tocar(t, find.text('Continuar: casa e horários'));
    await tocar(t, find.text('De segunda a sexta'));
    await tocar(t, find.text('Continuar: metas'));
    await tocar(t, find.text('Outro idioma'));
    await tocar(t, find.text('Terminar e ligar o guia'));
    final r = _e(c).r;
    expect([r.pronta, r.servicos, r.oQueVende, r.diasDeAula, r.fazAlmoco, r.metas], [true, true, 'doces', {1}, 'semana', ['idioma']]);
    await t.pump(const Duration(seconds: 7));
  });

  for (final (nome, largura, texto) in const [('normal', 390.0, 1.0), ('grande', 320.0, 1.6)]) {
    testWidgets('cada passo e cada tela cabem ($nome)', (t) async {
      if (pastaFotos.isNotEmpty) await t.runAsync(carregarLetras);
      Future<void> ver(String n) async {
        if (pastaFotos.isNotEmpty) t.view.physicalSize = Size(largura, nome == 'grande' ? 2600 : 1500);
        await assentar(t);
        expect(t.takeException(), isNull, reason: n);
        expect(find.textContaining(RegExp('null|NaN')), findsNothing, reason: n);
        await foto(t, 'serv_${nome}_$n');
        await t.pumpWidget(const SizedBox());
      }

      for (final dia in [{'servico': ''}, {'servico': 'foto', 'ini': 540, 'ate': 780}, {'servico': 'venda'}]) {
        final (c, _) = await _abrir(t, largura: largura, texto: texto, guia: dia);
        final passos = _e(c).passos, fim = <String, String>{};
        await t.pumpWidget(const SizedBox());
        for (final p in passos) {
          final (c2, _) = await _abrir(t, largura: largura, texto: texto, min: p.inicio, guia: {...dia, 'fim': {...fim}, 'jantar': 'eu'});
          expect(_e(c2).agora?.chave, p.chave);
          await ver('${dia['servico']}_${p.inicio}_${p.chave}');
          fim[p.chave] = 'fez';
        }
      }
      final fotos = _pessoa({..._rotina, 'fotos': [{'id': 'a', 'nome': 'Ensaio no parque', 'total': 400, 'feitas': 120, 'entrega': '2030-05-24'}, {'id': 'b', 'nome': 'Festa', 'total': 50, 'feitas': 50, 'entrega': '2030-05-22'}]});
      for (final (i, tela) in const <Widget>[MudouDia(), MudouDia(quando: true), FotosTela(), ClienteTela(), ServicosTela(), DiaSemServico(), AcordarTela(), MetasTela(), FamiliaVe(), MontarServicos(), MontarServicos(ajuste: true), DiaInteiro(), AjustesGuia(), AvisosGuiaTela()].indexed) {
        await _abrir(t, largura: largura, texto: texto, tela: tela, p: fotos, guia: {'servico': 'foto', 'ini': 540, 'ate': 780});
        await ver('tela$i');
      }
    });
  }
}
