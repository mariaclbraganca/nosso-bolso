import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/core/cuidar/exercicio/convite_dia.dart';
import 'package:nosso_bolso_v3/core/providers/comida_provider.dart';
import 'package:nosso_bolso_v3/core/services/app_navigator.dart';
import 'package:nosso_bolso_v3/screens/cuidar/exercicios/navegacao.dart';
import 'package:nosso_bolso_v3/screens/cuidar/familia/cartao_familia.dart';
import 'package:nosso_bolso_v3/screens/cuidar/familia/convite_respirar.dart';
import 'apoio_treino.dart';

const _tela = Scaffold(body: SingleChildScrollView(child: Column(children: [ConviteRespirar(), CartaoFamilia()])));
const _fala = 'Antes de olhar uma por uma, quer respirar comigo? Leva três minutos.';

void main() {
  test('convite do dia: três dias no máximo, na hora escolhida, e nunca para quem não quis hora', () {
    final manha = DateTime(2026, 1, 5, 10);
    expect(proximosConvites(manha, quando: 'trabalho', cuidouHoje: false), [DateTime(2026, 1, 5, 18, 30), DateTime(2026, 1, 6, 18, 30), DateTime(2026, 1, 7, 18, 30)]);
    expect(proximosConvites(manha, quando: 'trabalho', cuidouHoje: true).first, DateTime(2026, 1, 6, 18, 30));
    expect(proximosConvites(manha, quando: 'acordar', cuidouHoje: false).first, DateTime(2026, 1, 6, 7));
    expect(proximosConvites(manha, quando: 'varia', cuidouHoje: false), isEmpty);
    expect(proximosConvites(manha, quando: null, cuidouHoje: false), isEmpty);
  });

  testWidgets('semana cheia de contas: convida a respirar, sem valores, e "Agora não" cala a semana', (t) async {
    final a = ApiFalsa(p: treinando());
    await abrirJejum(t, a, tela: _tela, mais: [contasDaSemanaProvider.overrideWithValue(contasSemanaCheia)]);
    expect(find.text(_fala), findsOneWidget);
    expect(find.textContaining(r'R$'), findsNothing);
    await t.tap(find.text('Agora não'));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text(_fala), findsNothing);
    await fechar(t);
  });

  testWidgets('aceitar abre a respiração direto', (t) async {
    final c = await abrirJejum(t, ApiFalsa(p: treinando()), tela: _tela, mais: [contasDaSemanaProvider.overrideWithValue(6)]);
    await t.tap(find.text('Respirar 3 minutos'));
    await t.pump();
    expect(c.read(telaTreinoProvider), TelaTreino.treino);
    expect(c.read(andamentoProvider)!.sugestao.pratica, 'respirar');
    expect(Destino.values, contains(Destino.exercicios));
    await fechar(t);
  });

  for (final (nome, p, contas) in [
    ('semana leve', treinando(), 2),
    ('conversa desligada', {...treinando(), 'ligacoes': {'contas': false}}, 9),
    ('quem não fez a entrevista', <String, dynamic>{}, 9),
  ]) {
    testWidgets('sem convite: $nome', (t) async {
      await abrirJejum(t, ApiFalsa(p: p), tela: _tela, mais: [contasDaSemanaProvider.overrideWithValue(contas)]);
      expect(find.text(_fala), findsNothing);
      await fechar(t);
    });
  }

  testWidgets('família: soma, quem cuidou de si e só para quem participa', (t) async {
    final a = ApiFalsa(p: treinando())..familia = {'somados': 4, 'meta': 9, 'hoje': ['Ana', 'Bia'], 'participo': true};
    await abrirJejum(t, a, tela: _tela, mais: [contasDaSemanaProvider.overrideWithValue(0)]);
    expect(find.text('4 de 9 cuidados somados'), findsOneWidget);
    expect(find.text('Cuidaram de si hoje: Ana e Bia.'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    a.familia = {'somados': 4, 'meta': 9, 'hoje': ['Bia'], 'participo': false};
    await abrirJejum(t, a, tela: _tela, mais: [contasDaSemanaProvider.overrideWithValue(0)]);
    expect(find.text('A família nesta semana'), findsNothing);
    await fechar(t);
  });
}
