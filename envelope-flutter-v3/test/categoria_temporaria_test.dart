import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/core/providers/orcamento_mes_provider.dart';
import 'package:nosso_bolso_v3/ui/components/nb_components.dart';

void main() {
  test('Categoria temporária só vale no mês dela; fixa vale sempre', () {
    final temp = {'nome_envelope': 'Presente da Lara', 'temporaria_mes': '2026-12'};
    final fixa = {'nome_envelope': 'Lazer', 'temporaria_mes': null};
    expect(valeNoMes(temp, '2026-12'), isTrue);
    expect(valeNoMes(temp, '2027-01'), isFalse);
    expect(valeNoMes(fixa, '2027-01'), isTrue);
  });

  test('Nome da temporária leva a etiqueta', () {
    expect(EstadoEnvelope({'nome_envelope': 'Presente da Lara', 'temporaria_mes': '2026-12'}).nome, 'Presente da Lara · temporária');
    expect(EstadoEnvelope({'nome_envelope': 'Lazer'}).nome, 'Lazer');
  });
}
