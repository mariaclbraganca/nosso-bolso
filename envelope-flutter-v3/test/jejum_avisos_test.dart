import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/core/cuidar/jejum_avisos.dart';

void main() {
  List<AvisoJejum> avisos(DateTime agora, {DateTime? fim, DateTime? prox, bool agua = false, int bebeu = 0}) => avisosDoJejum(
      agora: agora, avisarFim: true, avisarComeco: true, avisarAgua: agua, aguaHoje: bebeu, metaAgua: 2000, fimDoJejum: fim, proximoInicio: prox);

  test('nenhum aviso entre 21h e 8h', () {
    for (var h = 0; h < 24; h++) {
      final l = avisos(DateTime(2026, 3, 9, 12), fim: DateTime(2026, 3, 10, h, 30), prox: DateTime(2026, 3, 10, h, 30), agua: true);
      expect(l.every((a) => !emSilencio(a.hora)), isTrue, reason: '$h h');
    }
  });

  test('fim de madrugada avisa às 8h; começo de noite não avisa atrasado', () {
    expect(avisos(DateTime(2026, 3, 9, 12), fim: DateTime(2026, 3, 9, 23)).single.hora, DateTime(2026, 3, 10, 8));
    expect(avisos(DateTime(2026, 3, 9, 12), prox: DateTime(2026, 3, 9, 22)), isEmpty);
    expect(avisos(DateTime(2026, 3, 9, 12), prox: DateTime(2026, 3, 9, 20)).single.hora, DateTime(2026, 3, 9, 19, 30));
  });

  test('água: para quando a meta do dia foi feita', () {
    final agora = DateTime(2026, 3, 9, 12);
    expect(avisos(agora, agua: true), hasLength(7));
    expect(avisos(agora, agua: true, bebeu: 2000).every((a) => a.hora.day == 10), isTrue);
  });
}
