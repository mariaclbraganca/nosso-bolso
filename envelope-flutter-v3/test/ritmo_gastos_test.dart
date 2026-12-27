import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/core/plano/duracao_compra.dart';
import 'package:nosso_bolso_v3/core/plano/ritmo_gastos.dart';

var _n = 0;
Map<String, dynamic> _t(String d, String nome, num v, {String env = 'a', String tipo = 'despesa', String? fora}) =>
    {'id': '${_n++}', 'data': d, 'descricao': nome, 'valor': v, 'envelope_id': env, 'tipo': tipo, 'deleted_at': fora};

final _hoje = DateTime.utc(2030, 3, 15);
List<Map<String, dynamic>> _casa() => [
      for (final m in ['01', '02', '03']) ...[
        _t('2030-$m-05', 'Nuvem', 20),
        for (var i = 1; i <= 5; i++) _t('2030-$m-${(i * 3).toString().padLeft(2, '0')}', 'Padaria $i/5', 10 + i),
        for (var i = 1; i <= 6; i++) _t('2030-$m-0$i', 'avulso ${String.fromCharCode(96 + int.parse(m) * 6 + i)}', 7),
      ],
      _t('2030-02-10', 'Geladeira', 900),
      _t('2030-02-11', 'Salário', 5000, tipo: 'receita'),
      _t('2030-02-12', 'Padaria', 999, fora: '2030-02-13'),
      _t('2029-12-05', 'Nuvem', 20),
    ];

void main() {
  test('nome igual apesar de parcela, nota e maiúscula', () {
    expect({nomeDoGasto('Posto Centro 2/3'), nomeDoGasto('POSTO CENTRO'), nomeDoGasto('Posto Centro (nota)'), nomeDoGasto('Posto Centro LTDA — 3 itens')}, {'posto centro'});
  });

  test('mensalidade, repete e uma vez só; nada conta duas vezes', () {
    final c = lerCompras(_casa()), g = separarGastos(c, _hoje);
    JeitoGasto de(String n) => g.firstWhere((x) => x.nome == n).jeito;
    expect(de('nuvem'), JeitoGasto.mensal);
    expect(g.firstWhere((x) => x.nome == 'nuvem').porMes, 20);
    expect(de('padaria'), JeitoGasto.repete);
    expect(g.firstWhere((x) => x.nome == 'padaria').porVez, 13);
    expect(de('geladeira'), JeitoGasto.eventual);
    final ids = [for (final x in g) ...x.compras.map((y) => y.id)];
    expect(ids.toSet().length, ids.length);
    expect(ids.length, c.where((x) => x.data.year == 2030).length);
    // 31 + 28 + 15 dias: o mês de hoje entra só até hoje.
    expect(g.firstWhere((x) => x.nome == 'geladeira').porMes, closeTo(900 / 74 * 30, .01));
  });

  test('dois meses: só é mensalidade com o mesmo valor e quase o mesmo dia', () {
    JeitoGasto j(String a, num x, String b, num y) =>
        separarGastos(lerCompras([..._casa(), _t(a, 'Música', x), _t(b, 'Música', y)]), _hoje).firstWhere((g) => g.nome == 'música').jeito;
    expect(j('2030-02-04', 35, '2030-03-05', 35), JeitoGasto.mensal);
    expect(j('2030-02-04', 35, '2030-03-15', 35), JeitoGasto.eventual);
    expect(j('2030-02-04', 35, '2030-03-05', 39), JeitoGasto.eventual);
  });

  test('mês quase sem lançamento não entra na média; sem dados, lista vazia', () {
    expect(mesesObservados(lerCompras(_casa())), {'2030-01', '2030-02', '2030-03'});
    expect(separarGastos(const [], _hoje), isEmpty);
  });

  test('sem nome, cada compra fica sozinha', () {
    final g = separarGastos(lerCompras([for (var i = 1; i <= 12; i++) _t('2030-03-${'$i'.padLeft(2, '0')}', '', 5)]), _hoje);
    expect(g.length, 12);
    expect(g.every((x) => x.jeito == JeitoGasto.eventual), true);
  });

  test('acima do costume: compara com o mesmo gasto, depois com a categoria', () {
    final l = lerCompras([..._casa(), _t('2030-03-14', 'Padaria', 60), _t('2030-03-14', 'Loja nova', 200), _t('2030-03-14', 'Padaria', 24), _t('2030-03-14', 'Outra', 500, env: 'sem história')]);
    final a = acimaDoCostume(l, DateTime.utc(2030, 3, 9), _hoje);
    expect([for (final x in a) x.compra.nome], ['loja nova', 'padaria']);
    expect(a.last.costume, 12.5);
  });

  test('duração pela quantidade: dobro da quantidade não é gasto maior por dia', () {
    final um = (data: DateTime.utc(2030, 1, 1), quantidade: 100.0, valor: 250.0), dois = (data: DateTime.utc(2030, 1, 31), quantidade: 200.0, valor: 600.0);
    final d = DuracaoCompra([dois, um]);
    expect(d.porDia, closeTo(100 / 30, .001));
    expect(d.dura, 60);
    expect(d.proxima, DateTime.utc(2030, 4, 1));
    expect(d.porMes, closeTo(300, .01));
    expect(d.mudouPreco, closeTo(.2, .001));
  });

  test('uma compra só: não inventa; usa o que a pessoa disse', () {
    final c = (data: DateTime.utc(2030, 1, 1), quantidade: 200.0, valor: 500.0);
    expect(DuracaoCompra([c]).dura, null);
    expect(DuracaoCompra([c], diasDitos: 60).porMes, closeTo(250, .01));
    expect(DuracaoCompra([c], diasDitos: 60).aprendeu, false);
    expect(DuracaoCompra([c, c]).dura, null);
    expect(DuracaoCompra(const []).porMes, null);
  });
}
