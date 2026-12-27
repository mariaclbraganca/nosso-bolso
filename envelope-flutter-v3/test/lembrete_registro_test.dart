import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/core/providers/cuidar_provider.dart';
import 'package:nosso_bolso_v3/core/services/lembrete_registro.dart';
import 'apoio_comida.dart';

void main() {
  test('avisa hoje só se ainda não registrou e não passou das 20h', () {
    expect(diasDoLembrete(DateTime(2030, 1, 30, 10), null).first, DateTime(2030, 1, 30, 20));
    expect(diasDoLembrete(DateTime(2030, 1, 30, 10), '2030-01-29').first, DateTime(2030, 1, 30, 20));
    expect(diasDoLembrete(DateTime(2030, 1, 30, 10), '2030-01-30').first, DateTime(2030, 1, 31, 20));
    expect(diasDoLembrete(DateTime(2030, 1, 30, 21), null).first, DateTime(2030, 1, 31, 20));
    final l = diasDoLembrete(DateTime(2030, 1, 30, 10), null);
    expect({for (final d in l) d.weekday}.length, 7);
  });

  testWidgets('guardar refeição de hoje avisa o celular; de ontem ou vazia, não', (t) async {
    var n = 0;
    CuidarNotifier.aoRegistrarHoje = () => n++;
    addTearDown(() => CuidarNotifier.aoRegistrarHoje = null);
    final c = await abrirComida(t, ApiFalsa(p: respondido()));
    final g = c.read(cuidarProvider.notifier), hoje = DateTime.now();
    await g.guardarDia(hoje, {'refeicoes': []});
    await g.guardarDia(hoje, {'agua': 1});
    await g.guardarDia(hoje.subtract(const Duration(days: 1)), {'refeicoes': [{'q': 'almoco'}]});
    expect(n, 0);
    await g.guardarDia(hoje, {'refeicoes': [{'q': 'almoco', 'h': '12:00', 'i': {'arroz': 1}}]});
    expect(n, 1);
  });
}
