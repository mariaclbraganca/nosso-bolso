import 'package:flutter/widgets.dart' show Size;
import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/core/cuidar/exercicio/andamento.dart';
import 'package:nosso_bolso_v3/core/cuidar/exercicio/escolha_treino.dart';
import 'package:nosso_bolso_v3/core/cuidar/exercicio/evolucao.dart';
import 'package:nosso_bolso_v3/core/providers/comida_provider.dart';
import 'package:nosso_bolso_v3/core/providers/treino_provider.dart';
import 'package:nosso_bolso_v3/screens/cuidar/exercicios/navegacao.dart';
import 'package:nosso_bolso_v3/screens/cuidar/familia/encontro_familia.dart';
import 'apoio_fotos.dart';
import 'apoio_treino.dart';

/// Seis semanas inventadas, com três retratos e um ajuste no registro.
ApiFalsa _api() => ApiFalsa(
      p: treinando(semanas: 6, entrevista: {'dores': ['ombros']}, ex: {
        'quer': {'med': true, 'foto': true},
        'protege': ['ombros'],
        'cont': 12,
        'ad': {
          'n': 14, 'dur': 8, 'dias': 3,
          'g': {'pernas': {'p': 1, 'x': 2, 'bom': 0, 'dif': 0, 'v': 6, 'f': 8}, 'empurrar': {'p': 1, 'x': 0, 'bom': 1, 'dif': 0, 'v': 5, 'f': 7}},
          'log': [{'t': 'Pernas subiram um passo.', 'q': 'Dois treinos seguidos fáceis.', 'l': false}],
        },
        'retr': [
          {'s': 1, 'm': [2, 1, 2], 'v': <String, int>{}, 'med': {'cintura': 96.0}},
          {'s': 5, 'm': [1, 0, 2], 'v': {'escada': 0, 'sono': 0, 'carga': 1}, 'med': {'cintura': 93.5}},
        ],
      }),
      d: [
        {'data': diaTexto(), 'chegada': {'como': 'bem'}},
        for (final i in const [2, 4, 7, 9, 12, 16, 20, 25, 30, 34]) {'data': diaTexto(i), 'chegada': {'como': 'bem'}, 'treinos': [treinoFeito(p: i.isEven ? 'forca' : 'yoga')]},
      ],
    );

void main() {
  for (final (nome, largura, texto) in const [('normal', 390.0, 1.0), ('pequeno', 320.0, 1.5)]) {
    Future<void> confere(WidgetTester t, String x) async {
      expect(t.takeException(), isNull);
      if (pastaFotos.isEmpty) return;
      t.view.physicalSize = Size(largura, nome == 'normal' ? 1700 : 2600);
      await t.pump(const Duration(milliseconds: 300));
      await foto(t, '${nome}_$x');
    }

    for (final x in TelaTreino.values) {
      for (final aba in x == TelaTreino.evolucao ? [0, 1, 2] : [0]) {
        testWidgets('${x.name} $aba cabe ($nome)', (t) async {
          if (pastaFotos.isNotEmpty) await t.runAsync(carregarLetras);
          final c = await abrirTreino(t, _api(), largura: largura, texto: texto);
          final m = c.read(meuTreinoProvider)!;
          c.read(abaEvolucaoProvider.notifier).state = aba;
          c.read(sugestaoProvider.notifier).state = x == TelaTreino.video ? const Sugestao('yoga', 'costas', 10, [], aula: (id: 'm_NPw5cr6iY', titulo: 'Aula de costas')) : null;
          c.read(aulaUltraxProvider.notifier).state = (mov: 'agacha', volta: TelaTreino.trilhas);
          c.read(rascunhoRetratoProvider.notifier).state = const Retrato(semana: 7);
          c.read(perguntaTreinoProvider.notifier).state = (n: 5, so: false);
          if (x == TelaTreino.treino) {
            c.read(andamentoProvider.notifier).state = Andamento(m.escolha, const Sugestao('forca', 'corpo', 8, []));
          }
          c.read(telaTreinoProvider.notifier).state = x;
          for (var i = 0; i < 4; i++) {
            await t.pump(const Duration(milliseconds: 400));
          }
          expect(c.read(telaTreinoProvider), x);
          await confere(t, '${x.name}$aba');
          await fechar(t);
        });
      }
    }
    for (final (m, texto2) in const [(MomentoHoje.perguntar, 'perguntar'), (MomentoHoje.propor, 'propor')]) {
      testWidgets('hoje, $texto2, cabe ($nome)', (t) async {
        if (pastaFotos.isNotEmpty) await t.runAsync(carregarLetras);
        final c = await abrirTreino(t, _api(), largura: largura, texto: texto);
        c.read(momentoHojeProvider.notifier).state = m;
        await t.pump(const Duration(milliseconds: 400));
        await confere(t, 'hoje_$texto2');
        await fechar(t);
      });
    }
    testWidgets('encontro da família: seis passos cabem ($nome)', (t) async {
      if (pastaFotos.isNotEmpty) await t.runAsync(carregarLetras);
      final a = _api();
      await abrirJejum(t, a, largura: largura, texto: texto, mais: [contasDaSemanaProvider.overrideWithValue(3)], tela: EncontroFamilia(FamiliaCuidando({
        'somados': 6, 'meta': 9, 'hoje': ['Ana'], 'participo': true,
        'encontro': {'acao': 'Uma refeição por dia juntos, sem celular', 'em': '2026-01-04', 'anterior': null},
      })));
      for (var i = 0; i < 6; i++) {
        await confere(t, 'encontro$i');
        if (i == 5) {
          final f = find.text('Conferir juntos as contas da semana');
          await t.ensureVisible(f);
          await t.tap(f);
          await t.pump();
        }
        final b = find.text(i == 5 ? 'Encerrar o encontro' : 'Continuar');
        await t.ensureVisible(b);
        await t.pump(const Duration(milliseconds: 300));
        await t.tap(b);
        await t.pump(const Duration(milliseconds: 400));
      }
      expect(a.nomes, contains('encontro'));
      await fechar(t);
    });
  }
}
