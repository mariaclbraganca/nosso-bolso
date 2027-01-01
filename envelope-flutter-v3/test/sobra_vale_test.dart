import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/core/plano/cartoes.dart';
import 'package:nosso_bolso_v3/core/plano/sobra_vale.dart';
import 'package:nosso_bolso_v3/core/providers/cartoes_provider.dart';
import 'package:nosso_bolso_v3/core/providers/compras_provider.dart';
import 'package:nosso_bolso_v3/core/providers/contas_provider.dart';
import 'package:nosso_bolso_v3/core/providers/envelopes_provider.dart';
import 'package:nosso_bolso_v3/core/providers/fixos_provider.dart';
import 'package:nosso_bolso_v3/core/providers/mes_provider.dart';
import 'package:nosso_bolso_v3/core/providers/orcamento_mes_provider.dart';
import 'package:nosso_bolso_v3/core/providers/plano_provider.dart';
import 'package:nosso_bolso_v3/core/providers/transacoes_provider.dart';
import 'package:nosso_bolso_v3/core/providers/usuarios_provider.dart';

const _gasto = {'2026-10': 600.0, '2026-11': 550.25, '2026-12': 850.75};
double _credito(String _) => 600;

class _Perfil extends PerfilUsuarioNotifier {
  @override
  Future<Map<String, dynamic>?> build() async => {'id': 'u1', 'nome': 'Ana', 'familia_id': 'f1', 'role': 'admin'};
}

void main() {
  test('sobra passa adiante e o que estourou desconta', () {
    expect(sobraDoVale('2026-10', _gasto, _credito), 0);
    expect(sobraDoVale('2026-12', _gasto, _credito), 49.75);
    expect(sobraDoVale('2027-01', _gasto, _credito), -201.0);
    // Fevereiro continua a conta, não recomeça.
    expect(sobraDoVale('2027-02', {..._gasto, '2027-01': 500}, _credito), -101.0);
  });

  test('mês sem compra no vale ou sem crédito não conta', () {
    expect(sobraDoVale('2027-03', {'2026-12': 650, '2027-02': 550}, _credito), 0); // −50 e +50; janeiro vazio fica de fora
    expect(sobraDoVale('2027-01', _gasto, (_) => 0), 0);
    expect(sobraDoVale('2027-01', const {}, _credito), 0);
  });

  test('crédito de cada mês, não o de hoje', () {
    expect(sobraDoVale('2027-01', {'2026-11': 600, '2026-12': 600}, (m) => m == '2026-11' ? 600 : 650), 50);
  });

  Future<dynamic> limite(String mes, {bool semResposta = false}) async {
    Map<String, dynamic> t(String data, double v, {String env = 'va', String? forma}) =>
        {'id': '$data$v', 'tipo': 'despesa', 'data': data, 'valor': v, 'envelope_id': env, 'forma_pagamento': forma};
    final c = ProviderContainer(overrides: [
      perfilUsuarioLogadoProvider.overrideWith(_Perfil.new),
      listaUsuariosProvider.overrideWith((ref) => Stream.value(const [])),
      mesAtualProvider.overrideWith((ref) => mes),
      envelopesProvider.overrideWith((ref) => Stream.value([
            {'id': 'va', 'nome_envelope': 'Vale Alimentação', 'valor_planejado': 700},
            {'id': 'extra', 'nome_envelope': 'Complemento', 'valor_planejado': 100},
          ])),
      transacoesStreamProvider.overrideWith((ref) => Stream.value([
            t('2026-10-05', 300.50),
            t('2026-10-20', 299.50, env: 'extra', forma: 'va'), // vale fora da categoria também conta
            t('2026-11-10', 550.25),
            t('2026-12-10', 700.75),
            t('2026-12-30', 150),
          ])),
      entradasMesProvider.overrideWith((ref, m) => m.compareTo('2026-12') < 0 && semResposta
          ? Future.error('sem internet')
          : Future.value([{'id': m, 'tipo': 'vale', 'valor': 600.0}])),
      compromissosCartaoProvider.overrideWith((ref) async => const []),
      orcamentoMesProvider.overrideWith((ref, m) async => const <String, double>{}),
      estimativasMesProvider.overrideWith((ref, m) async => const <String, double>{}),
      contasMesProvider.overrideWith((ref, m) async => const []),
      fixosMesAtualProvider.overrideWithValue(const []),
      comprasPendentesProvider.overrideWith((ref) async => const []),
      cartoesProvider.overrideWith((ref) async => const <Cartao>[]),
    ]);
    addTearDown(c.dispose);
    c.listen(limiteMesProvider, (_, __) {});
    for (var i = 0; i < 6; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    return c.read(limiteMesProvider).requireValue;
  }

  test('no app: dezembro segue 649,75 e janeiro já desconta a compra de 30/12', () async {
    final dez = await limite('2026-12');
    expect(dez.limiteVa, closeTo(649.75, 0.001));
    expect(dez.disponivelVa, closeTo(-201.0, 0.001));
    final jan = await limite('2027-01');
    expect(jan.disponivelVa, closeTo(399.0, 0.001));
  });

  test('sem internet nos meses antigos: usa o crédito de hoje, não zera', () async {
    expect((await limite('2027-01', semResposta: true)).disponivelVa, closeTo(399.0, 0.001));
  });
}
