import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/core/futuro/futuro_base.dart';
import 'package:nosso_bolso_v3/core/plano/fatura_cartao.dart';
import 'package:nosso_bolso_v3/core/plano/plano_mensal.dart';
import 'package:nosso_bolso_v3/core/providers/fixos_provider.dart';
import 'package:nosso_bolso_v3/core/providers/futuro_provider.dart';
import 'package:nosso_bolso_v3/core/providers/plano_mensal_provider.dart';
import 'package:nosso_bolso_v3/core/providers/plano_provider.dart';
import 'package:nosso_bolso_v3/core/providers/transacoes_provider.dart';

void main() {
  final hoje = mesDeHoje(), mes = somarMeses(hoje, 1), depois = somarMeses(hoje, 3);

  PlanoMensal plano({required bool rascunho}) => PlanoMensal(
        mes: mes,
        rascunho: rascunho,
        categorias: const [
          CategoriaPlano(env: {'id': 'm', 'nome_envelope': 'Mercado', 'valor_planejado': 900}, valor: 1500), // sugestão
          CategoriaPlano(env: {'id': 'l', 'nome_envelope': 'Lazer', 'valor_planejado': 400}, valor: 250, definido: true),
          CategoriaPlano(env: {'id': 't', 'nome_envelope': 'Festa', 'temporaria_mes': 'x'}, valor: 300, definido: true),
        ],
        receitas: const [
          {'nome': 'Salário', 'valor': 5000, 'valor_recebido': 5200, 'recebido': true, 'recorrente': true, 'tipo': 'dinheiro', 'quem': 'Ana'},
          {'nome': 'Bico', 'valor': 300, 'recebido': true, 'recorrente': false, 'tipo': 'eventual'},
        ],
        incertas: const [
          {'nome': 'Aluguel', 'valor': 1000, 'tipo': 'eventual'},
          {'nome': 'Vale', 'valor': 700, 'tipo': 'vale'},
        ],
        contas: const [
          {'nome': 'Aluguel', 'valor': 2000, 'recorrente': true},
          {'nome': 'IPVA', 'valor': 800, 'recorrente': false},
        ],
        faturas: const [],
        parcelas: 0,
        reservas: const [],
      );

  Future<FuturoBase> montar(PlanoMensal p) async {
    final pedidos = <String>[];
    final c = ProviderContainer(overrides: [
      planoMensalProvider.overrideWith((ref, m) {
        pedidos.add(m);
        return AsyncValue.data(p);
      }),
      orcadoGravadoProvider.overrideWith((ref, m) async => {'m': 950.0}),
      transacoesStreamProvider.overrideWith((ref) => Stream.value(const [])),
      resumosPlanoProvider.overrideWith((ref, m) => const []),
      compromissosCartaoProvider.overrideWith((ref) async => const []),
      contasAbertasProvider.overrideWith((ref) async => [
            {'nome': 'Seguro', 'valor': 600, 'vencimento': '$depois-10', 'recorrente': false},
            {'nome': 'Fatura Banco', 'valor': 999, 'vencimento': '$depois-07'},
          ]),
      fixosStreamProvider.overrideWith((ref) => Stream.value([
            {'nome': 'Aluguel', 'valor': 2100, 'mes': depois},
            {'nome': 'Excluída', 'valor': 50, 'mes': depois, 'deleted_at': 'x'},
          ])),
    ]);
    addTearDown(c.dispose);
    c.listen(futuroBaseProvider, (_, __) {});
    await Future<void>.delayed(const Duration(milliseconds: 20));
    final b = c.read(futuroBaseProvider).requireValue;
    expect(pedidos.toSet(), {mes}); // só o mês que vem: os outros não são criados no servidor
    return b;
  }

  test('primeiro mês é o plano; os outros repetem o que é certo', () async {
    final b = await montar(plano(rascunho: false));
    expect(somaLinhas(b.receitas(0)), 5500);
    expect(somaLinhas(b.receitas(1)), 5000);
    expect(somaLinhas(b.contas(0)), 2800);
    expect(somaLinhas(b.contas(1)), 2000);
    expect(somaLinhas(b.contas(2)), 2700); // aluguel com o valor do mês + seguro, sem a fatura
    expect(b.orcado, 1750);
    expect(b.soNoPrimeiro, 300);
    expect(b.resultado(0, CenarioFuturo.orcado), 5500 - 2800 - 1750 - 300);
    expect([for (final r in b.incertas) r.nome], ['Aluguel']); // o vale é à parte
  });

  test('plano ainda não salvo usa o orçado de hoje, não a sugestão', () async {
    final b = await montar(plano(rascunho: true));
    expect({for (final c in b.categorias) c.id: c.valor}, {'m': 950.0, 'l': 250.0});
  });

  test('compras por categoria e 13º saem das transações', () {
    final t = [
      {'tipo': 'despesa', 'envelope_id': 'a', 'data': '2026-10-01', 'valor': 1},
      {'tipo': 'despesa', 'envelope_id': 'a', 'data': '2026-12-31', 'valor': 1},
      {'tipo': 'despesa', 'envelope_id': 'a', 'data': '2026-09-30', 'valor': 1},
      {'tipo': 'despesa', 'envelope_id': 'a', 'data': '2026-11-10', 'valor': 1, 'deleted_at': 'x'},
      {'tipo': 'receita', 'data': '2026-12-21', 'valor': 3000, 'descricao': '13º salário (restante)'},
      {'tipo': 'receita', 'data': '2026-12-06', 'valor': 5000, 'descricao': 'Salário'},
    ];
    expect(comprasPorCategoria(t, '2027-01'), {'a': 2});
    expect(decimoTerceiroRecebido(t, '2026-12'), 3000);
    expect(decimoTerceiroRecebido(t, '2027-05'), 3000);
    expect(decimoTerceiroRecebido(t, '2026-11'), 0);
  });
}
