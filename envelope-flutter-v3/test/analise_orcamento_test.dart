import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/core/plano/analise_orcamento.dart';

void main() {
  EnvAnalise e(String id, double orcado, double media) => (id: id, nome: id, orcado: orcado, media: media);

  test('não fecha: sugere baixar quem está acima da média, pausar reserva e cobrir', () {
    final a = analisarOrcamento(
      sobra: -300,
      envelopes: [e('mercado', 2800, 2500), e('lazer', 200, 520), e('farmacia', 100, 95)],
      reservasMensais: [(nome: 'Manutenção', valor: 200)],
    );
    expect(a.fecha, isFalse);
    expect(a.riscos.map((r) => r.env.id), ['lazer']); // 520 − 200 = 320 ≥ max(30, 78)
    expect(a.estouroPrevisto, 320);
    final red = a.sugestoes.firstWhere((s) => s.chave == 'red-mercado');
    expect(red.alvo, 2500);
    expect(red.efeito, 300);
    expect(a.sugestoes.any((s) => s.chave == 'red-farmacia'), isFalse); // 100 − 100 < 10
    expect(a.sugestoes.firstWhere((s) => s.chave == 'pausa-Manutenção').efeito, 200);
    expect(a.sugestoes.last.chave, 'cobrir');
  });

  test('fecha: sobe quem está abaixo da média e divide a sobra', () {
    final a = analisarOrcamento(sobra: 1000, envelopes: [e('lazer', 200, 515), e('mercado', 2500, 2400)]);
    expect(a.fecha, isTrue);
    final sub = a.sugestoes.firstWhere((s) => s.chave == 'sub-lazer');
    expect(sub.alvo, 520);
    expect(sub.efeito, -320);
    expect(a.sugestoes.any((s) => s.chave.startsWith('red-')), isFalse); // com sobra, não corta
    expect(a.sugestoes.firstWhere((s) => s.chave == 'emerg').efeito, 500);
  });

  test('sugestão aplicada continua na lista para desfazer', () {
    // lazer já subido para 520 (antes 200): sem risco, mas a sugestão fica
    final a = analisarOrcamento(sobra: 680, envelopes: [e('lazer', 520, 515)], antes: {'sub-lazer': 200});
    expect(a.riscos, isEmpty);
    expect(a.sugestoes.firstWhere((s) => s.chave == 'sub-lazer').efeito, -320);
  });
}
