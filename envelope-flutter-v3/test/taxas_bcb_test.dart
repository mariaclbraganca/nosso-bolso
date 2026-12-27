import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nosso_bolso_v3/core/services/bcb_service.dart';
import 'package:nosso_bolso_v3/screens/planos/simulador_realocacao_screen.dart';

void main() {
  TaxasBrasil taxas(double selic, {double? poupanca}) =>
      TaxasBrasil.doAno(selic: selic, cdi: selic - .1, ipca: 4.5, referencia: 'teste', poupanca: poupanca);

  test('taxa do ano vira taxa do mês, e 12 meses devolvem a do ano', () {
    final t = taxas(13.75);
    expect(t.selicMensal, closeTo(1.079, .001));
    expect(t.selicAnual, closeTo(13.75, .0001));
    expect(projetarValor(10000, t.selicMensal, 12), closeTo(11375, .01));
    expect(projetarValor(10000, t.cdiMensal, 12), closeTo(11365, .01));
  });

  test('poupança: oficial quando existe; sem ela, a regra da lei', () {
    expect(taxas(13.75, poupanca: .67).poupancaMensal, .67);
    expect(taxas(13.75).poupancaMensal, .5);
    expect(TaxasBrasil.mensalDe(5.6), closeTo(taxas(8).poupancaMensal, .0001));
  });

  test('sem o Banco Central, a reserva também é taxa de mês', () async {
    final t = await http.runWithClient(BcbService.buscar, () => MockClient((_) async => http.Response('fora do ar', 503)));
    expect(t.selicMensal, closeTo(1.08, .01));
    expect(t.dataReferencia, contains('aproximadas'));
  });

  test('cada série vai para a taxa certa e nenhum destino passa de 1,1% ao mês', () async {
    const serie = {'432': '13.75', '4389': '13.65', '13522': '4.82', '195': '0.6694'};
    final t = await http.runWithClient(
      BcbService.buscar,
      () => MockClient((r) async => http.Response('[{"valor":"${serie[RegExp(r'sgs\.(\d+)').firstMatch(r.url.path)![1]]}"}]', 200)),
    );
    expect(t.selicAnual, closeTo(13.75, .0001));
    expect(t.cdiMensal, closeTo(1.072, .001));
    expect(t.ipcaAnual, 4.82);
    expect(t.poupancaMensal, .6694);
    for (final d in destinosInvestimento) {
      expect(d.taxaMensal(t), inInclusiveRange(.6, 1.1), reason: d.nome);
    }
  });
}
