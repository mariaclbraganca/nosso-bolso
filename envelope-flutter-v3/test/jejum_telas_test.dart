import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/core/cuidar/horarios.dart';
import 'package:nosso_bolso_v3/core/providers/cuidar_provider.dart';
import 'package:nosso_bolso_v3/core/providers/jejum_provider.dart';
import 'package:nosso_bolso_v3/core/services/api_service.dart' show ApiException;
import 'package:nosso_bolso_v3/screens/cuidar/jejum/navegacao.dart';
import 'package:nosso_bolso_v3/screens/shell/abas_modulos.dart';
import 'apoio_jejum.dart';

void main() {
  DateTime atras(int h) => DateTime.now().subtract(Duration(hours: h, minutes: 1));

  for (final (largura, texto) in [(320.0, 1.0), (320.0, 1.5), (390.0, 1.0), (800.0, 1.0)]) {
    testWidgets('todas as telas cabem em ${largura.round()} px, texto $texto', (t) async {
      for (final ativo in [true, false]) {
        final c = await abrirJejum(t, ApiFalsa(p: {...semCasos, 'jejum': {'plano': 14, 'peso': true}}),
            linhas: [...semanaInventada(), if (ativo) linha('a', atras(9), null, meta: 16)], largura: largura, texto: texto);
        for (final tela in TelaJejum.values) {
          if (tela == TelaJejum.resumo) {
            if (!ativo) continue;
            c.read(encerramentoProvider.notifier).state = (inicio: atras(9), fim: DateTime.now(), como: 'ok');
          }
          c.read(telaJejumProvider.notifier).state = tela;
          await assentar(t);
          expect(t.takeException(), isNull, reason: '$tela em jejum: $ativo');
          if (find.byType(BarraJejum).evaluate().isNotEmpty) {
            expect(t.getSize(find.byType(BarraJejum)).height, lessThan(110), reason: 'a barra não pode cobrir a tela');
          }
          expect(find.textContaining(r'R$'), findsNothing);
        }
        await t.pumpWidget(const SizedBox());
      }
    });
  }

  testWidgets('primeira vez: pergunta de saúde uma vez, depois começa', (t) async {
    final api = ApiFalsa();
    final c = await abrirJejum(t, api);
    expect(find.text('Quando quiser, é só começar'), findsOneWidget);
    await tocar(t, find.text('Começar jejum de 12 horas'));
    expect(find.text('Algum destes casos é o seu?'), findsOneWidget);
    await tocar(t, find.text('Nenhum'));
    await tocar(t, find.text('Continuar'));
    expect(find.text('Quando você parou de comer?'), findsOneWidget);
    await tocar(t, find.text('Começar'));
    expect(api.ultima('comecar'), isA<(DateTime, num)>().having((v) => v.$2, 'plano', 12));
    expect(c.read(jejumAtivoProvider)!.id, 'novo');
    expect(find.text('Encerrar jejum'), findsOneWidget);
    expect(find.text('Digestão'), findsOneWidget);
  });

  testWidgets('caso de saúde fecha o jejum e pode ser revisto', (t) async {
    final api = ApiFalsa();
    await abrirJejum(t, api);
    await tocar(t, find.text('Começar jejum de 12 horas'));
    await tocar(t, find.text('Diabetes'));
    await tocar(t, find.text('Continuar'));
    expect(find.textContaining('conversa com o médico antes'), findsOneWidget);
    expect(api.nomes, isNot(contains('comecar')));
    await tocar(t, find.text('Rever minha resposta'));
    await tocar(t, find.text('Nenhum'));
    await tocar(t, find.text('Continuar'));
    expect(find.text('Começar jejum de 12 horas'), findsOneWidget);
  });

  testWidgets('encerrar antes da hora: confirma, resume e guarda sem culpa', (t) async {
    final api = ApiFalsa(p: semCasos);
    final c = await abrirJejum(t, api, linhas: [linha('a', atras(9), null, meta: 16)]);
    expect(find.text('Usando a reserva'), findsOneWidget);
    await tocar(t, find.text('Encerrar jejum'));
    expect(find.textContaining('Se o corpo pediu, pode parar'), findsOneWidget);
    await tocar(t, find.text('Encerrar agora'));
    expect(find.textContaining('Muito bem! Diga como está'), findsOneWidget);
    await tocar(t, find.text('Sem forças'));
    await tocar(t, find.text('Guardar'));
    expect(api.ultima('encerrar'), ('a', false, 'fraco'));
    expect(c.read(telaJejumProvider), TelaJejum.hoje);
    expect(find.textContaining('próximo em 14 horas'), findsOneWidget);
    expect(c.read(meuJejumProvider)!.plano, 14);
  });

  testWidgets('servidor recusou: a tela volta ao que estava', (t) async {
    final api = ApiFalsa(p: semCasos)..recusa = const ApiException('Não deu.', 409);
    final c = await abrirJejum(t, api, linhas: [linha('a', atras(9), null)]);
    await tocar(t, find.text('Encerrar jejum'));
    await tocar(t, find.text('Encerrar agora'));
    await tocar(t, find.text('Guardar'));
    expect(c.read(jejumAtivoProvider), isNotNull);
    expect(find.text('Não deu.'), findsOneWidget);
    await t.pump(const Duration(seconds: 6));
  });

  testWidgets('água, plano e descanso guardam na hora', (t) async {
    final api = ApiFalsa(p: semCasos);
    final c = await abrirJejum(t, api, linhas: semanaInventada());
    c.read(telaJejumProvider.notifier).state = TelaJejum.agua;
    await assentar(t);
    await tocar(t, find.bySemanticsLabel('Bebi 250 ml'));
    expect((api.ultima('dia') as (String, Map)).$2, {'agua_ml': 250});
    expect(find.text('Faltam 1750 ml'), findsOneWidget);
    c.read(telaJejumProvider.notifier).state = TelaJejum.planos;
    await assentar(t);
    await tocar(t, find.text('16:8'));
    expect(c.read(meuJejumProvider)!.plano, 16);
    expect(c.read(telaJejumProvider), TelaJejum.jejum);
    c.read(telaJejumProvider.notifier).state = TelaJejum.meu;
    await assentar(t);
    final antes = c.read(meuJejumProvider)!.cuidados;
    await tocar(t, find.text('Adicionar registro'));
    final d = somaDias(DateTime.now(), -4);
    await tocar(t, find.text('${semanaCurta[diaDaSemana(d)]}, ${d.day}'));
    await tocar(t, find.text('Foi dia de descanso'));
    expect(api.ultima('dia'), isA<(String, Map)>().having((v) => v.$1, 'data', chaveDia(d)));
    expect(c.read(meuJejumProvider)!.cuidados, antes + 1);
  });

  testWidgets('sem internet a mudança fica na fila e segue depois', (t) async {
    final api = ApiFalsa(p: semCasos);
    final c = await abrirJejum(t, api);
    api.semInternet = true;
    await t.runAsync(() => c.read(cuidarProvider.notifier).guardarDia(DateTime.now(), {'agua_ml': 500}));
    expect(c.read(meuJejumProvider)!.agua(DateTime.now()), 500);
    expect(api.nomes, isEmpty);
    api.semInternet = false;
    await t.runAsync(() => c.read(cuidarProvider.notifier).atualizar());
    expect(api.nomes, ['dia']);
    expect(c.read(meuJejumProvider)!.agua(DateTime.now()), 500);
  });

  testWidgets('voltar do aparelho: de dentro para o jejum, do jejum para Alimentação', (t) async {
    final c = await abrirJejum(t, ApiFalsa(p: semCasos));
    c.read(abaAlimentacaoProvider.notifier).state = 2;
    c.read(telaJejumProvider.notifier).state = TelaJejum.planos;
    await assentar(t);
    await t.binding.handlePopRoute();
    await assentar(t);
    expect(c.read(telaJejumProvider), TelaJejum.jejum);
    await t.binding.handlePopRoute();
    await assentar(t);
    expect(c.read(abaAlimentacaoProvider), 0);
  });
}
