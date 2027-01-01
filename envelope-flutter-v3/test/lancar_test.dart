import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/core/plano/plano_mes.dart';
import 'package:nosso_bolso_v3/core/providers/envelopes_provider.dart';
import 'package:nosso_bolso_v3/core/providers/plano_provider.dart';
import 'package:nosso_bolso_v3/core/providers/usuarios_provider.dart';
import 'package:nosso_bolso_v3/screens/lancar/lancar.dart';
import 'package:nosso_bolso_v3/ui/theme/nb_theme.dart';

final _envs = <Map<String, dynamic>>[
  {'id': 'pets', 'nome_envelope': 'Pets', 'valor_planejado': 100},
  {'id': 'va', 'nome_envelope': 'Vale Alimentação', 'valor_planejado': 700},
];

LimiteMes _limite({bool comAluguel = false}) => LimiteMes(
      mes: '2026-10',
      receitas: [
        const {'tipo': 'dinheiro', 'valor': 5200.0},
        const {'tipo': 'vale', 'valor': 700.0},
        if (comAluguel) const {'id': 'al', 'nome': 'Aluguel da casa', 'tipo': 'eventual', 'valor': 1000.0, 'recebido': false},
      ],
      contasDoMes: const [
        {'valor': 4050.50, 'recorrente': true},
      ],
      compromissos: const [
        {'descricao': 'Parcelas', 'valor': 2142.50, 'mes_fatura': '2026-11'},
      ],
      envelopes: [_envs.first],
      compras: const [(valor: 56, envelopeId: null, forma: 'credito')],
    );

Widget _app(Widget folha, {bool comAluguel = false}) => ProviderScope(
      overrides: [
        envelopesViseisProvider.overrideWithValue(_envs),
        limiteMesProvider.overrideWith((ref) => AsyncValue.data(_limite(comAluguel: comAluguel))),
        perfilUsuarioLogadoProvider.overrideWith(() => _PerfilFixo()),
        listaUsuariosProvider.overrideWith((ref) => Stream.value([
              {'id': 'u1', 'nome': 'Ana Souza'},
              {'id': 'u2', 'nome': 'Ana'},
            ])),
      ],
      child: MaterialApp(theme: nossoBolsoTheme(), home: Scaffold(body: SingleChildScrollView(child: folha))),
    );

class _PerfilFixo extends PerfilUsuarioNotifier {
  @override
  Future<Map<String, dynamic>?> build() async => {'id': 'u1', 'nome': 'Ana Souza', 'familia_id': 'f1'};
}

void main() {
  testWidgets('Compra parcelada mostra o efeito no mês e a linha de meses', (t) async {
    t.view.physicalSize = const Size(1200, 3600);
    t.view.devicePixelRatio = 2.5;
    addTearDown(t.view.reset);
    await t.pumpWidget(_app(const SheetCompra()));
    await t.pump();
    await t.enterText(find.byType(TextField).first, '3000');
    await t.tap(find.text('Pets'));
    await t.pump();
    await t.tap(find.text('À vista'));
    await t.pumpAndSettle();
    await t.tap(find.text('Parcelada em 7x').last);
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    expect(find.text('Efeito desta compra neste mês'), findsOneWidget);
    expect(find.text(brl(-384.58)), findsOneWidget); // pode gastar 100 − 56 − 428,58 (1ª leva o centavo)
    expect(find.text('Pets fica ${brl(328.58)} acima do orçado.'), findsOneWidget);
    expect(find.textContaining('1ª de ${brl(428.58)} + 6x de ${brl(428.57)} (total ${brl(3000)})'), findsOneWidget);
    expect(find.text('7/7'), findsOneWidget);
    expect(find.text('mai'), findsOneWidget);
  });

  testWidgets('Receita: destino muda a prévia', (t) async {
    t.view.physicalSize = const Size(1200, 3000);
    t.view.devicePixelRatio = 2.5;
    addTearDown(t.view.reset);
    await t.pumpWidget(_app(const SheetReceita()));
    await t.pump();
    await t.pump();
    expect(find.text('QUEM RECEBEU'), findsNothing); // é sempre quem está logado
    await t.tap(find.text('Outra receita')); // o salário ainda não caiu: pergunta antes
    await t.pump();
    await t.enterText(find.byType(TextField).first, '1000');
    await t.pump();
    expect(find.text('Vai sair da reserva até o salário'), findsOneWidget); // receita entra no caixa
    expect(find.textContaining('reduz o que sai da reserva'), findsOneWidget);
    await t.tap(find.text('Guardar na reserva'));
    await t.pump();
    expect(find.text('Guardado na reserva neste mês'), findsOneWidget);
    expect(find.textContaining('Não muda o limite do mês'), findsOneWidget);
  });

  testWidgets('Receita: pergunta se é a prevista (aluguel) antes de criar outra', (t) async {
    t.view.physicalSize = const Size(1200, 3000);
    t.view.devicePixelRatio = 2.5;
    addTearDown(t.view.reset);
    await t.pumpWidget(_app(const SheetReceita(), comAluguel: true));
    await t.pump();
    await t.pump();
    expect(find.text('É UMA DAS RECEITAS PREVISTAS?'), findsOneWidget);
    expect(find.text('VALOR RECEBIDO'), findsNothing); // primeiro escolhe
    await t.tap(find.textContaining('Aluguel da casa ·'));
    await t.pump();
    expect(find.text('Confirmar recebimento'), findsOneWidget);
    expect(find.text('DESTINO DO DINHEIRO'), findsNothing); // a prevista já sabe o destino
    expect(find.text('1000,00'), findsOneWidget);
    await t.tap(find.text('Outra receita'));
    await t.pump();
    expect(find.text('DESTINO DO DINHEIRO'), findsOneWidget);
    expect(find.text('Lançar receita'), findsOneWidget);
  });
}
