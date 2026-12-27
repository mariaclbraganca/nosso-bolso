import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:nosso_bolso_v3/core/plano/contas_proximas.dart' show mesDoDia;
import 'package:nosso_bolso_v3/core/providers/cartoes_provider.dart';
import 'package:nosso_bolso_v3/core/providers/envelopes_provider.dart';
import 'package:nosso_bolso_v3/core/providers/seu_dia_provider.dart';
import 'package:nosso_bolso_v3/core/providers/transacoes_provider.dart';
import 'package:nosso_bolso_v3/core/plano/cartoes.dart';
import 'package:nosso_bolso_v3/core/viver/contas_em_fila.dart';
import 'package:nosso_bolso_v3/screens/config/ajudas_tela.dart';
import 'package:nosso_bolso_v3/screens/cuidar/jejum/jejum_screen.dart';
import 'package:nosso_bolso_v3/screens/lancar/despesa_passos.dart';
import 'package:nosso_bolso_v3/screens/lancar/gravar_compra.dart';
import 'package:nosso_bolso_v3/screens/planos/conta_por_vez.dart';
import 'package:nosso_bolso_v3/ui/theme/nb_theme.dart' show brl;
import 'apoio_fotos.dart';
import 'apoio_comida.dart';

final _agora = DateTime.now(), _mes = mesDoDia(_agora);
String _dia(int mais) => DateTime(_agora.year, _agora.month, _agora.day + mais).toIso8601String().substring(0, 10);
Map<String, dynamic> _conta(String nome, int mais, double v, {bool paga = false}) => {'id': nome, 'nome': nome, 'valor': v, 'origem': 'boleto', 'vencimento': _dia(mais), 'mes': _mes, 'pago': paga};

Future<void> _abrir(WidgetTester t, Widget tela, ApiFalsa api, {double largura = 390, double texto = 1, List<Map<String, dynamic>> contas = const [], List<Override> mais = const []}) async {
  await t.pumpWidget(const SizedBox());
  await abrirJejum(t, api, largura: largura, texto: texto, tela: tela, mais: [
    contasDoMesTodasProvider.overrideWithValue(contas),
    cartoesProvider.overrideWith((ref) async => const [Cartao(id: 'c1', nome: 'Roxo', diaFechamento: 1, diaVencimento: 7, principal: true), Cartao(id: 'c2', nome: 'Azul', diaFechamento: 1, diaVencimento: 7)]),
    transacoesStreamProvider.overrideWith((ref) => Stream.value(const [])),
    envelopesProvider.overrideWith((ref) => Stream.value(const [
          {'id': 'mer', 'nome_envelope': 'Supermercado', 'valor_planejado': 1500},
          {'id': 'far', 'nome_envelope': 'Farmácia', 'valor_planejado': 200},
          {'id': 'va', 'nome_envelope': 'Vale Alimentação', 'valor_planejado': 700},
        ])),
    ...mais,
  ]);
}

Future<void> _valor(WidgetTester t, String numeros) async {
  for (final n in numeros.split('')) {
    await tocar(t, find.widgetWithText(InkWell, n).first);
  }
}

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));

  test('Fila de contas: vencida primeiro, sem dia no fim, paga fora', () {
    final f = contasEmFila([_conta('B', 3, 1), _conta('A', -2, 1), {'id': 'z', 'nome': 'Z', 'pago': false}, _conta('P', 0, 1, paga: true)], _agora);
    expect([for (final c in f) c['nome']], ['A', 'B', 'Z']);
    expect([quandoVence(-2), quandoVence(0), quandoVence(1), quandoVence(null)], ['Venceu há 2 dias', 'Vence hoje', 'Vence amanhã', 'Sem dia marcado']);
  });

  test('Cartão só vai no crédito, e o padrão sem cadastro não vai', () {
    expect(cartaoParaGravar('credito', 'c2'), 'c2');
    expect(cartaoParaGravar('pix', 'c2'), null);
    expect(cartaoParaGravar('credito', Cartao.padrao.id), null);
  });

  testWidgets('Despesa: uma pergunta por vez, confere e muda sem perder nada', (t) async {
    await _abrir(t, const DespesaPassos(), ApiFalsa(p: respondido()));
    await tocar(t, find.text('Pronto'));
    expect(find.text('Quanto você gastou?'), findsOneWidget); // sem valor, não anda
    await _valor(t, '4590');
    await tocar(t, find.text('Pronto'));
    expect(find.text('Com o que você gastou ${brl(45.9)}?'), findsOneWidget);
    expect(find.text('Vale Alimentação'), findsNothing);
    await tocar(t, find.text('Farmácia'));
    await tocar(t, find.text('Crédito'));
    await tocar(t, find.text('Azul'));
    expect(find.text('Crédito, Azul'), findsOneWidget);
    await tocar(t, find.byTooltip('Mais vezes'));
    expect(find.text('2 vezes de ${brl(22.95)}'), findsOneWidget);
    await tocar(t, find.widgetWithText(TextButton, 'Mudar').at(1));
    await tocar(t, find.text('Supermercado'));
    expect(find.text('Supermercado'), findsOneWidget);
    expect(find.text(brl(45.9)), findsOneWidget);
    await tocar(t, find.widgetWithText(TextButton, 'Mudar').at(2));
    await tocar(t, find.text('Vale-alimentação'));
    expect(find.text('Gasto com'), findsNothing);
    expect(find.text('Em quantas vezes?'), findsNothing);
  });

  testWidgets('Conta por vez: deixar para depois mostra a próxima', (t) async {
    await _abrir(t, const ContaPorVez(), ApiFalsa(p: respondido()), contas: [_conta('Luz', 3, 142.3), _conta('Internet', 0, 99.9)]);
    expect(find.text('Internet'), findsOneWidget);
    expect(find.text('Depois falta mais 1 conta.'), findsOneWidget);
    await tocar(t, find.text('Lembrar mais tarde'));
    expect(find.text('Luz'), findsOneWidget);
    await tocar(t, find.text('Lembrar no dia'));
    expect(find.textContaining('Já olhamos todas'), findsOneWidget);
  });

  testWidgets('Ajudas: letra e desenho valem só para a pessoa e na hora', (t) async {
    final api = ApiFalsa(p: respondido());
    await _abrir(t, const AjudasTela(), api);
    await tocar(t, find.text('Grande'));
    expect('${api.ultima('perfil')}', contains('letra: 1'));
    await tocar(t, find.text('Desenho dos personagens'));
    expect('${api.ultima('perfil')}', contains('boneco: false'));
  });

  testWidgets('Jejum: a raposa diz o que fazer e dá para descansar', (t) async {
    final api = ApiFalsa(p: respondido());
    await _abrir(t, const Scaffold(body: JejumScreen()), api);
    expect(find.textContaining('Já terminou de comer?'), findsOneWidget);
    await tocar(t, find.text('Hoje quero descansar do jejum'));
    expect((api.ultima('dia') as (String, Map)).$2['descanso'], true);
    expect(find.text('Hoje quero descansar do jejum'), findsNothing);
  });

  for (final (largura, texto, pre) in const [(390.0, 1.0, 'g'), (320.0, 1.5, 'gp')]) {
    testWidgets('Telas cabem em $largura com letra $texto', (t) async {
      await carregarLetras();
      final api = ApiFalsa(p: respondido());
      Future<void> f(String n) async {
        expect(t.takeException(), isNull, reason: n);
        await foto(t, '${pre}_$n');
      }

      await _abrir(t, const DespesaPassos(), api, largura: largura, texto: texto);
      await _valor(t, '4590');
      await f('gasto1');
      await tocar(t, find.text('Pronto'));
      await f('gasto2');
      await tocar(t, find.text('Farmácia'));
      await f('gasto3');
      await tocar(t, find.text('Crédito'));
      await f('gasto3b');
      await tocar(t, find.text('Azul'));
      await f('gasto4');
      await _abrir(t, const ContaPorVez(), api, largura: largura, texto: texto, contas: [_conta('Luz', 3, 142.3), _conta('Internet', 0, 99.9)]);
      await f('conta');
      await _abrir(t, const AjudasTela(), api, largura: largura, texto: texto);
      await f('ajudas');
      await _abrir(t, const Scaffold(body: JejumScreen()), api, largura: largura, texto: texto);
      await f('jejum');
    });
  }
}
