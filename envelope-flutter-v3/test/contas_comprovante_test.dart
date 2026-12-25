import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/core/plano/cartoes.dart';
import 'package:nosso_bolso_v3/core/services/comprovante_service.dart';
import 'package:nosso_bolso_v3/core/services/gemini_decision_service.dart';
import 'package:nosso_bolso_v3/core/services/sugestao_envelope_service.dart';
import 'package:nosso_bolso_v3/screens/planos/contas_tab.dart';

void main() {
  const nu = Cartao(id: 'n', nome: 'Nubank', diaFechamento: 30, diaVencimento: 7, principal: true);
  const al = Cartao(id: 'a', nome: 'Cartão Bia', diaFechamento: 7, diaVencimento: 14);

  test('sem IA: casa a conta pelo valor que falta, só se for única', () {
    final contas = [
      {'id': '1', 'nome': 'Aluguel', 'valor': 1250.0},
      {'id': '2', 'nome': 'Plano de saúde', 'valor': 890.4},
      {'id': '3', 'nome': 'Energia', 'valor': 890.4},
    ];
    expect(ComprovanteService.casarPorValor(1250, contas)?['id'], '1');
    expect(ComprovanteService.casarPorValor(890.4, contas), isNull); // duas iguais: o usuário escolhe
    expect(ComprovanteService.casarPorValor(100, contas), isNull);
  });

  test('fatura já lançada como conta não aparece duas vezes', () {
    final cartoes = [nu, al];
    expect(faturaJaLancada(nu, cartoes, [{'nome': 'Fatura Azul'}]), isTrue);
    expect(faturaJaLancada(nu, cartoes, [{'nome': 'Fatura Cartão Bia'}]), isFalse);
    expect(faturaJaLancada(al, cartoes, [{'nome': 'Cartão Bia'}]), isTrue);
    expect(faturaJaLancada(al, cartoes, [{'nome': 'Fatura Nubank'}]), isFalse);
    expect(faturaJaLancada(al, cartoes, [{'nome': 'Fatura Cartão Bia'}]), isTrue);
    // nomes como a família costuma escrever, com e sem a tabela de cartões
    final dez = [{'nome': 'Fatura Azul'}, {'nome': 'Cartão Bia'}];
    expect(faturaJaLancada(nu, cartoes, dez), isTrue);
    expect(faturaJaLancada(al, cartoes, dez), isTrue);
    expect(faturaJaLancada(Cartao.padrao, const [Cartao.padrao], dez), isTrue);
    expect(faturaJaLancada(Cartao.padrao, const [Cartao.padrao], [{'nome': 'Cartão Bia'}]), isFalse);
    // pagar a fatura da Bia pelo app não esconde a do Nubank
    expect(faturaJaLancada(nu, cartoes, [{'nome': 'Fatura Cartão Bia'}]), isFalse);
  });

  test('ids aceitos pela API do Decision 2', () {
    final ids = GeminiDecisionService.idsPara(['Água e Luz', 'Água e Luz', 'Saúde (Plano de saúde)']);
    expect(ids.keys.toList(), ['agua_e_luz', 'agua_e_luz_2', 'saude_plano_de_saude']);
  });

  test('envelope pelo histórico: mesmo estabelecimento ao menos 2 vezes', () {
    Map<String, dynamic> d(String desc, String env) => {'tipo': 'despesa', 'descricao': desc, 'envelope_id': env};
    final hist = [d('Drogasil Centro', 'farm'), d('DROGASIL 123', 'farm'), d('Drogasil', 'merc'), d('Shell Select', 'comb')];
    expect(envelopePeloHistorico('Drogasil centro', hist, {'farm', 'merc', 'comb'}), 'farm');
    expect(envelopePeloHistorico('Shell Select', hist, {'farm', 'merc', 'comb'}), isNull); // só 1 vez
    expect(envelopePeloHistorico('Drogasil centro', hist, {'merc'}), isNull); // envelope excluído não vale
  });
}
