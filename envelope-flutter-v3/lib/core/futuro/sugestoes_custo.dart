/// Atalhos do simulador: só preenchem sugestões de custo. A conta, o
/// diagnóstico e a ajuda são os mesmos para qualquer um.
library;

import 'simulacao.dart';

/// Juros médios por mês (Banco Central, séries 25471 e 25497). Estes valem
/// se a consulta falhar.
typedef TaxasCredito = ({double veiculo, double imovel});
const TaxasCredito taxasPadrao = (veiculo: 1.97, imovel: 1.10);

class AtalhoSimulacao {
  const AtalhoSimulacao(this.tipo, this.emoji, this.nome, this.custos, {this.dias = 1, this.nomeLivre = false});
  final String tipo;
  final String emoji;
  final String nome;
  final List<CustoSimulado> custos;
  final int dias;

  /// A pessoa dá o nome (o do atalho não diz o que é).
  final bool nomeLivre;
}

CustoSimulado _c(String emoji, String nome, PorCusto por,
        {double valor = 0, int antes = 0, Pagamento pag = Pagamento.vista, int n = 12, int dur = 0}) =>
    CustoSimulado(id: nome, emoji: emoji, nome: nome, por: por, valor: valor, mesesAntes: antes, pagamento: pag, parcelas: n, duracao: dur);

final atalhos = <AtalhoSimulacao>[
  AtalhoSimulacao('viagem', '✈️', 'Viagem', dias: 5, [
    _c('🎫', 'Passagem', PorCusto.pessoa, antes: 2),
    _c('⛽', 'Combustível', PorCusto.km),
    _c('🛣️', 'Pedágio', PorCusto.total),
    _c('🏨', 'Hospedagem', PorCusto.noite),
    _c('🍽️', 'Alimentação', PorCusto.pessoaDia),
    _c('🎡', 'Passeios', PorCusto.pessoa),
    _c('🚕', 'Transporte no local', PorCusto.dia),
    _c('🛍️', 'Compras e lembranças', PorCusto.total),
    _c('🩺', 'Seguro viagem', PorCusto.pessoa),
    _c('🛟', 'Imprevistos', PorCusto.folga, valor: 10),
  ]),
  AtalhoSimulacao('carro', '🚗', 'Carro', [
    _c('🚗', 'Preço do carro', PorCusto.total, pag: Pagamento.parcelado, n: 48),
    _c('📄', 'Documentação e transferência', PorCusto.total),
    _c('🛡️', 'Seguro', PorCusto.ano),
    _c('🧾', 'IPVA', PorCusto.ano),
    _c('🔧', 'Manutenção', PorCusto.mes),
    _c('⛽', 'Combustível a mais', PorCusto.mes),
  ]),
  AtalhoSimulacao('casa', '🏠', 'Casa', [
    _c('🏠', 'Preço do imóvel', PorCusto.total, pag: Pagamento.financiado, n: 360),
    _c('📄', 'ITBI e cartório', PorCusto.maior, valor: 5),
    _c('🚚', 'Mudança', PorCusto.total),
    _c('🛋️', 'Móveis e reforma', PorCusto.total),
    _c('🏢', 'Condomínio', PorCusto.mes),
    _c('🧾', 'IPTU', PorCusto.ano),
  ]),
  AtalhoSimulacao('curso', '🎓', 'Curso', [
    _c('📝', 'Matrícula', PorCusto.total),
    _c('🎓', 'Mensalidade', PorCusto.mes, dur: 12),
    _c('📚', 'Material', PorCusto.total),
    _c('🚌', 'Transporte', PorCusto.mes, dur: 12),
  ]),
  AtalhoSimulacao('mudar', '📦', 'Mudar uma conta', nomeLivre: true, [
    _c('📦', 'Novo valor da conta', PorCusto.mes),
    _c('🚚', 'Custo da mudança', PorCusto.total),
    _c('📄', 'Multa ou taxa', PorCusto.total),
  ]),
  AtalhoSimulacao('outro', '✨', 'Qualquer outra coisa', nomeLivre: true, [
    _c('🛒', 'Compra', PorCusto.total),
    _c('👷', 'Mão de obra', PorCusto.total),
    _c('🔁', 'Gasto todo mês', PorCusto.mes),
    _c('🛟', 'Imprevistos', PorCusto.folga, valor: 10),
  ]),
];

AtalhoSimulacao atalhoDe(String tipo) => atalhos.firstWhere((a) => a.tipo == tipo, orElse: () => atalhos.last);

/// Sugestão pronta para editar, com id próprio e os juros médios de hoje.
CustoSimulado daSugestao(CustoSimulado sugestao, TaxasCredito taxas) => CustoSimulado.deMapa({
      ...sugestao.paraMapa(),
      'id': novoId(),
      'juros': switch (sugestao.pagamento) {
        Pagamento.vista => 0,
        Pagamento.parcelado => taxas.veiculo,
        Pagamento.financiado => taxas.imovel,
      },
    });
