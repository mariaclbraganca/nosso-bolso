import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/core/plano/cartoes.dart';
import 'package:nosso_bolso_v3/core/plano/forma_do_cupom.dart';
import 'package:nosso_bolso_v3/core/plano/pendentes_fatura.dart';
import 'package:nosso_bolso_v3/core/providers/cartoes_provider.dart';
import 'package:nosso_bolso_v3/core/providers/envelopes_provider.dart';
import 'package:nosso_bolso_v3/core/providers/plano_provider.dart';
import 'package:nosso_bolso_v3/core/providers/usuarios_provider.dart';
import 'package:nosso_bolso_v3/screens/compras/nfce_fluxo.dart';
import 'package:nosso_bolso_v3/screens/lancar/lancar.dart';
import 'package:nosso_bolso_v3/ui/theme/nb_theme.dart';

String _nota(List<String> formas) => [
      r'Valor a pagar R$:', '50,00', 'Forma de pagamento:', r'Valor pago R$:',
      for (final f in formas) ...[f, '50,00'],
      'Troco', 'NaN', 'Informação dos Tributos Totais Incidentes',
    ].join('\n');

class _Perfil extends PerfilUsuarioNotifier {
  @override
  Future<Map<String, dynamic>?> build() async => {'id': 'u1', 'nome': 'Ana', 'familia_id': 'f1'};
}

Widget _app(Map<String, dynamic> captura, {List<Cartao> cartoes = const [Cartao.padrao]}) => ProviderScope(
      overrides: [
        envelopesViseisProvider.overrideWithValue([
          {'id': 'm', 'nome_envelope': 'Mercado', 'valor_planejado': 500},
        ]),
        limiteMesProvider.overrideWith((ref) => const AsyncValue.loading()),
        perfilUsuarioLogadoProvider.overrideWith(() => _Perfil()),
        cartoesProvider.overrideWith((ref) async => cartoes),
      ],
      child: MaterialApp(
        theme: nossoBolsoTheme(),
        home: Scaffold(body: SingleChildScrollView(child: SheetCompra(captura: captura))),
      ),
    );

void main() {
  test('Lê a forma escrita na nota', () {
    expect(formaDoCupom(_nota(['Cartão de Crédito'])), 'credito');
    expect(formaDoCupom(_nota(['Cartão de Débito'])), 'debito');
    expect(formaDoCupom(_nota(['Pagamento Instantâneo (PIX)'])), 'pix');
    expect(formaDoCupom(_nota(['Vale Alimentação'])), 'va');
  });

  test('Na dúvida não chuta: a tela pergunta', () {
    expect(formaDoCupom(_nota(['Cartão de Crédito', 'Vale Alimentação'])), isNull);
    expect(formaDoCupom(_nota(['Cartão de Crédito', 'Dinheiro'])), isNull);
    expect(formaDoCupom(_nota(['Outros'])), isNull);
    expect(formaDoCupom('PIX CARAMELO 50G\n3,00'), isNull);
    expect(formaDoCupom(''), isNull);
  });

  test('A forma vai do cupom ao servidor e a escolha da tela vai na confirmação', () {
    Map<String, dynamic> corpo(String? f) => montarBodyIngestao(familiaId: 'f', qrUrl: 'u', extraido: const {}, forma: f);
    expect(corpo('credito')['forma_pagamento'], 'credito');
    expect(corpo(null).containsKey('forma_pagamento'), isFalse);
    final c = corpoDaConfirmacao(
        captura: {'compra_id': 'c'}, envelopeId: 'e', perfil: {'id': 'u', 'familia_id': 'f'}, parcelas: 1, forma: 'pix');
    expect(c['forma_pagamento'], 'pix');
    expect(c.containsKey('cartao_id'), isFalse);
    final n = corpoDaConfirmacao(captura: {'compra_id': 'c'}, envelopeId: 'e', perfil: {'id': 'u', 'familia_id': 'f'},
        parcelas: 3, forma: 'credito', cartaoId: 'bia', mesParcela2: '2026-04');
    expect((n['cartao_id'], n['mes_fatura_parcela2']), ('bia', '2026-04'));
  });

  test('Origem conhecida continua valendo', () {
    expect(formaConhecida({'tipo_notificacao': 'pix_enviado'}), 'pix');
    expect(formaConhecida({'tipo_notificacao': 'compra'}), 'credito');
    expect(formaConhecida({'fonte': 'ifood'}), 'va');
    expect(formaConhecida({'forma_pagamento': 'debito'}), 'pix');
    expect(formaConhecida({}), isNull);
    expect(formaDaCaptura({}), 'credito');
  });

  testWidgets('Sem forma, a tela pergunta; depois da escolha a explicação some', (t) async {
    t.view.physicalSize = const Size(1080, 3000);
    t.view.devicePixelRatio = 2.6;
    addTearDown(t.view.reset);
    await t.pumpWidget(_app({'compra_id': 'c', 'supermercado': 'Loja', 'valor_total': 50.0, 'envelope_id': 'm'}));
    await t.pump();
    expect(find.text('COMO ESTA COMPRA FOI PAGA?'), findsOneWidget);
    await t.tap(find.text('Crédito'));
    await t.pumpAndSettle();
    expect(find.text('COMO ESTA COMPRA FOI PAGA?'), findsNothing);
    expect(find.text('FORMA DE PAGAMENTO'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('Com a forma lida no cupom, já vem marcada', (t) async {
    t.view.physicalSize = const Size(1080, 3000);
    t.view.devicePixelRatio = 2.6;
    addTearDown(t.view.reset);
    await t.pumpWidget(_app(
        {'compra_id': 'c', 'supermercado': 'Loja', 'valor_total': 50.0, 'envelope_id': 'm', 'forma_pagamento': 'credito'}));
    await t.pump();
    expect(find.text('COMO ESTA COMPRA FOI PAGA?'), findsNothing);
  });

  testWidgets('Compra capturada no crédito deixa escolher o cartão', (t) async {
    const bia = Cartao(id: 'bia', nome: 'Bia', diaFechamento: 7, diaVencimento: 14);
    await t.pumpWidget(_app({'compra_id': 'c', 'supermercado': 'Loja', 'valor_total': 50.0, 'data_compra': '2026-01-10', 'forma_pagamento': 'credito'},
        cartoes: const [Cartao.padrao, bia]));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('CARTÃO'), findsOneWidget);
    await t.ensureVisible(find.text('Bia'));
    await t.tap(find.text('Bia'));
    await t.pump();
    expect(t.takeException(), isNull);
  });
}
