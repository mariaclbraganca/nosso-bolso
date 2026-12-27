import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/core/plano/plano_mensal.dart';
import 'package:nosso_bolso_v3/core/plano/relatorio_semana.dart';
import 'package:nosso_bolso_v3/core/plano/ritmo_gastos.dart';

CategoriaPlano cat(String id, double valor, double gasto) => CategoriaPlano(env: {'id': id, 'nome_envelope': id}, valor: valor, gasto: gasto);

PlanoMensal plano(List<CategoriaPlano> c, {double freela = 0, double sem = 0}) => PlanoMensal(
      mes: '2030-05', rascunho: false, categorias: c, semCategoria: sem,
      receitas: [
        {'tipo': 'dinheiro', 'valor': 5000},
        if (freela > 0) {'tipo': 'eventual', 'recebido': true, 'valor': 999, 'valor_recebido': freela},
      ],
      incertas: const [{'tipo': 'eventual', 'valor': 700}],
      contas: const [{'nome': 'Aluguel', 'valor': 3000}, {'nome': 'Luz', 'valor': 200}],
      faturas: const [], parcelas: 800, reservas: const []);

var _id = 0;
CompraLida compra(int mes, int dia, double v, {String nome = 'padaria', String c = 'mercado'}) =>
    (id: '${_id++}', nome: nome, categoria: c, data: DateTime.utc(2030, mes, dia), valor: v);

void main() {
  final hoje = DateTime(2030, 5, 19, 18); // domingo, faltam 12 dias

  test('como o mês começa: só o freela que já caiu conta', () {
    final r = RelatorioSemana(plano: plano([cat('mercado', 1500, 600)], freela: 200), compras: const [], hoje: hoje);
    expect(r.comeca, 4000);
    expect(r.entraCerto, 5000);
    expect(r.precisaDeFreela, 500);
    expect(r.freelaRecebido, 200);
    expect(r.faltaDeFreela, 300);
    expect(r.semanasQueFaltam, 2);
  });

  test('mês coberto não pede freela nem fica negativo', () {
    final r = RelatorioSemana(plano: plano([cat('mercado', 500, 100)]), compras: const [], hoje: hoje);
    expect([r.precisaDeFreela, r.faltaDeFreela, r.faltaNesteRitmo], [0, 0, 0]);
  });

  test('cada categoria no seu passo', () {
    final r = RelatorioSemana(
        plano: plano([cat('a', 100, 130), cat('b', 100, 80), cat('c', 100, 60), cat('d', 0, 40)]), compras: const [], hoje: hoje);
    expect({for (final c in r.categorias) c.categoria.id: c.passo},
        {'a': PassoDaCategoria.passou, 'b': PassoDaCategoria.rapido, 'c': PassoDaCategoria.noRitmo, 'd': PassoDaCategoria.semPlano});
  });

  test('gasto sem categoria também aparece: nada fica escondido', () {
    final r = RelatorioSemana(plano: plano([cat('mercado', 500, 100)], sem: 50), compras: const [], hoje: hoje);
    expect(r.gasto, 150);
  });

  test('a semana vai de segunda a domingo e compara com a anterior', () {
    final r = RelatorioSemana(plano: plano([cat('mercado', 500, 100)]), hoje: hoje, compras: [
      compra(5, 13, 10), compra(5, 19, 20), compra(5, 12, 40), compra(5, 6, 5), compra(5, 5, 99), compra(5, 20, 77),
      compra(5, 15, 300, c: 'vale'),
    ]);
    expect(r.inicioDaSemana.weekday, DateTime.monday);
    expect(r.gastoDaSemana, 30);
    expect(r.gastoDaSemanaAnterior, 45);
  });

  test('compra fora do costume conta uma vez só na previsão', () {
    final antes = [for (var d = 1; d <= 20; d += 2) compra(4, d, 10)];
    final doMes = [for (var d = 1; d <= 19; d++) compra(5, d, 10)];
    final grande = compra(5, 14, 400);
    final comum = RelatorioSemana(plano: plano([cat('mercado', 500, 190)]), compras: [...antes, ...doMes], hoje: hoje);
    final fora = RelatorioSemana(plano: plano([cat('mercado', 500, 590)]), compras: [...antes, ...doMes, grande], hoje: hoje);
    expect(comum.fecha, closeTo(310, .01));
    expect(fora.umaVezSo, 400);
    expect(fora.fecha, closeTo(710, .01));
    expect(fora.passa, closeTo(210, .01));
    expect(fora.acima.single.compra.valor, 400);
    expect(fora.podePorDia, 0);
    expect(comum.podePorDia, closeTo(310 / 12, .01));
  });

  test('último dia do mês: a previsão é o que já foi gasto', () {
    final r = RelatorioSemana(plano: plano([cat('mercado', 500, 310)]), compras: const [], hoje: DateTime(2030, 5, 31));
    expect([r.restam, r.fecha, r.podePorDia, r.semanasQueFaltam], [0, 310, 0, 1]);
    expect(r.cedoParaPrever, isFalse);
    expect(RelatorioSemana(plano: r.plano, compras: const [], hoje: DateTime(2030, 6, 2)).cedoParaPrever, isTrue);
  });
}
