import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/core/futuro/acoes_futuro.dart';
import 'package:nosso_bolso_v3/core/futuro/custos.dart';
import 'package:nosso_bolso_v3/core/futuro/futuro_base.dart';
import 'package:nosso_bolso_v3/core/futuro/simulacao.dart';
import 'package:nosso_bolso_v3/core/futuro/simulacoes_guardadas.dart';
import 'package:nosso_bolso_v3/core/futuro/simulador.dart';
import 'apoio_futuro.dart';

CustoSimulado c(String nome, PorCusto por, double valor,
        {int antes = 0, Pagamento pag = Pagamento.vista, int n = 12, double juros = 0, double entrada = 0, int km = 0, double kml = 0, int dur = 0}) =>
    CustoSimulado(id: nome, emoji: '🏷️', nome: nome, por: por, valor: valor, mesesAntes: antes, pagamento: pag,
        parcelas: n, jurosMes: juros, entrada: entrada, km: km, kmPorLitro: kml, duracao: dur);

Simulacao viagem({String tipo = 'viagem', int pessoas = 3, int dias = 5}) =>
    Simulacao(id: 's', tipo: tipo, nome: 'Férias', quando: '2027-12', pessoas: pessoas, dias: dias, custos: [
      c('Passagem', PorCusto.pessoa, 450, antes: 2),
      c('Hospedagem', PorCusto.noite, 250),
      c('Alimentação', PorCusto.pessoaDia, 70),
      c('Passeios', PorCusto.pessoa, 150),
      c('Transporte', PorCusto.dia, 60),
      c('Imprevistos', PorCusto.folga, 10),
    ]);

void main() {
  final sim = Simulador(familia(), CenarioFuturo.orcado);

  test('próximos meses: conta conferida à mão', () {
    final b = familia();
    expect(b.resultado(0, CenarioFuturo.orcado), closeTo(-2475.00, 0.01));
    expect(b.resultado(9, CenarioFuturo.orcado), closeTo(-1685.00, 0.01));
    expect(b.resultado(0, CenarioFuturo.orcado) - b.resultado(0, CenarioFuturo.media), closeTo(2090.00, 0.01));
    expect(b.alivio(1), closeTo(420.00, 0.01)); // Clínica e Bicicleta terminam em janeiro
    expect(b.nome(12), 'janeiro de 2028');
    expect(ultimoMes(p('x', 1, 9, 10)), '2027-02');
  });

  test('custos da viagem: total, pessoas e dias', () {
    expect(sim.conta(viagem()).total, closeTo(4565, 0.01));
    expect(sim.conta(viagem(pessoas: 2)).total, closeTo(3520, 0.01));
    expect(sim.conta(viagem(dias: 6)).total, closeTo(5137, 0.01));
    final km = c('Combustível', PorCusto.km, 6, km: 1000, kml: 10);
    expect(valorDoCusto(viagem(), km), closeTo(600, 0.01));
  });

  test('genérico: os mesmos custos dão a mesma conta em qualquer tipo', () {
    final base = sim.diagnostico(viagem());
    for (final t in ['carro', 'casa', 'curso', 'mudar', 'outro']) {
      final d = sim.diagnostico(viagem(tipo: t));
      expect((d.falta, d.extra, d.pior, d.doObjetivo), (base.falta, base.extra, base.pior, base.doObjetivo));
      expect(sim.veredito(viagem(tipo: t)), sim.veredito(viagem()));
    }
  });

  test('parcela igual, financiado e percentual do maior', () {
    final carro = Simulacao(id: 'c', tipo: 'carro', nome: 'Carro', quando: '2028-01', custos: [
      c('Preço', PorCusto.total, 60000, entrada: 20000, pag: Pagamento.parcelado, n: 48, juros: 1.97),
    ]);
    expect(sim.conta(carro).parcela, closeTo(1296.13, 0.01));
    expect(sim.conta(carro).naHora, 20000);
    final casa = Simulacao(id: 'k', tipo: 'casa', nome: 'Casa', quando: '2029-01', contasQueSaem: const ['Aluguel', 'Condomínio'], custos: [
      c('Imóvel', PorCusto.total, 300000, entrada: 60000, pag: Pagamento.financiado, n: 360, juros: 1.10),
      c('Cartório', PorCusto.maior, 5),
    ]);
    expect(sim.conta(casa).parcela, closeTo(3306.67, 0.01));
    expect(sim.conta(casa).naHora, closeTo(75000, 0.01));
    expect(sim.conta(casa).contasQueSaem, closeTo(2500, 0.01));
  });

  test('diagnóstico separa o objetivo dos meses no vermelho', () {
    final d = sim.diagnostico(viagem());
    expect(d.ok, isFalse);
    expect(d.doObjetivo, closeTo(4565, 0.01));
    expect(d.falta, greaterThan(d.doObjetivo));
  });

  test('renda extra calculada fecha a conta e a primeira data confere', () {
    final s = viagem();
    final com = s.copyWith(rendaExtra: sim.diagnostico(s).extra + 0.01);
    expect(sim.diagnostico(com).ok, isTrue);
    expect(sim.veredito(com), Veredito.cabe);
    expect(sim.andou(com), 100);
    expect(sim.primeiraData(s), isNull); // falta todo mês: esperar não resolve
    final cedo = com.copyWith(quando: '2027-02');
    final data = sim.primeiraData(cedo)!;
    expect(sim.diagnostico(cedo.copyWith(quando: data)).ok, isTrue);
  });

  test('gasto mensal: pesa no mês, respeita a duração e pode aliviar', () {
    final s = Simulacao(id: 'q', tipo: 'curso', nome: 'Curso', quando: '2027-03', custos: [c('Mensalidade', PorCusto.mes, 300, dur: 6)]);
    expect(sim.fluxo(s, 1).porMes, 0);
    expect(sim.fluxo(s, 2).porMes, 300);
    expect(sim.fluxo(s, 7).porMes, 300);
    expect(sim.fluxo(s, 8).porMes, 0);
    final troca = Simulacao(id: 'm', tipo: 'mudar', nome: 'Mudar', quando: '2027-03',
        contasQueSaem: const ['aluguel'], custos: [c('Aluguel novo', PorCusto.mes, 1800)]);
    expect(sim.conta(troca).mes, closeTo(-200, 0.01));
    expect(sim.veredito(troca), Veredito.melhora);
  });

  test('ações saem dos dados: não mexem em saúde e não repetem categoria', () {
    final acoes = acoesPossiveis(familia());
    final chaves = [for (final x in acoes) x.chave];
    expect(chaves, contains('espacar:r'));
    expect(chaves, isNot(contains('reduzir:r')));
    expect(chaves, contains('pausar:youtube premium'));
    expect(chaves.where((k) => k.endsWith(':f') || k.endsWith(':p')), isEmpty);
    expect(acoes.firstWhere((x) => x.chave == 'reduzir:l').porMes, closeTo(126, 0.01));
    expect(acoes.firstWhere((x) => x.chave == 'reduzir:m').porMes, closeTo(110, 0.01));
    expect(acoes.last.incerta, isTrue);
  });

  test('plano mais leve usa só o necessário', () {
    final folgada = Simulador(familia(receitas: [l('Salário', 8400)]), CenarioFuturo.orcado);
    final s = Simulacao(id: 'x', tipo: 'outro', nome: 'Curso', quando: '2027-02', custos: [c('Mensal', PorCusto.mes, 600)]);
    final leve = folgada.maisLeve(s);
    expect(folgada.diagnostico(s).ok, isFalse);
    expect(folgada.diagnostico(leve).ok, isTrue);
    expect(leve.acoes.length, lessThan(folgada.acoes.length));
    expect(folgada.veredito(s), Veredito.comAjustes);
  });

  test('quanto guardar por mês respeita o que vence antes da data', () {
    final cedo = Simulacao(id: 'g', tipo: 'outro', nome: 'X', quando: '2027-07', custos: [c('Passagem', PorCusto.total, 2850, antes: 2)]);
    expect(sim.guardarPorMes(cedo), (valor: 712.5, ate: 4)); // vence em maio: 4 meses, e não 6
    final noDia = cedo.comCusto(c('Hotel', PorCusto.total, 3000));
    expect(sim.guardarPorMes(noDia).ate, 6);
    expect(sim.guardarPorMes(noDia).valor, closeTo(975, 0.001));
    expect(sim.guardarPorMes(noDia.copyWith(jaTem: 9000)).valor, 0);
  });

  test('sem valor nenhum: falta orçar', () {
    expect(sim.veredito(Simulacao(id: 'v', tipo: 'outro', nome: 'X', quando: '2027-05', custos: [c('A', PorCusto.total, 0)])), Veredito.faltaOrcar);
  });

  test('guardar e ler; versão antiga vira custo mensal', () {
    final s = viagem().copyWith(acoes: ['decimo'], jaTem: 10, metaId: 'm1');
    expect(Simulacao.deMapa(s.paraMapa()).paraMapa(), s.paraMapa());
    expect(lerSimulacoes('estragado'), isEmpty);
    final antiga = migrarSimulacoesAntigas('[{"nome":"Apto","receita":5000,"itens":[{"nome":"Aluguel","valor":2000}]}]', '2027-02').single;
    expect((antiga.nome, antiga.custos.single.por, antiga.custos.single.valor), ('Apto', PorCusto.mes, 2000.0));
  });

  test('erros do formulário de custo', () {
    String? erro(CustoSimulado x) => erroDoCusto(viagem().comCusto(x), x);
    expect(erro(c('', PorCusto.total, 1)), isNotNull);
    expect(erro(c('A', PorCusto.km, 6)), contains('distância'));
    expect(erro(c('A', PorCusto.total, 100, pag: Pagamento.parcelado, entrada: 200)), contains('entrada'));
    expect(erro(c('A', PorCusto.total, 100, pag: Pagamento.parcelado, juros: 20)), contains('juros'));
    expect(erro(c('A', PorCusto.total, 100)), isNull);
  });
}
