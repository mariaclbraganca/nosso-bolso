import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/core/services/pix_nubank.dart';

void main() {
  test('Pix enviado, nos jeitos que o aviso pode vir', () {
    for (final t in const [
      r'Você enviou R$ 50,00 para Ana Souza.',
      r'Você fez um Pix de R$ 50,00 para Ana Souza',
      r'Você enviou uma transferência de R$ 50,00 para Ana Souza.',
      r'Transferência enviada Você transferiu R$ 50,00 para Ana Souza',
      r'Sua transferência de R$ 50,00 para Ana Souza foi realizada com sucesso.',
      r'Pix enviado: R$ 50,00 para Ana Souza',
      r'Pix realizado! R$ 50,00 para Ana Souza.',
      r'Pix enviado para Ana Souza no valor de R$ 50,00',
    ]) {
      expect(lerPixNubank(t), (recebido: false, valor: 50.0, nome: 'Ana Souza'), reason: t);
    }
  });

  test('Pix recebido continua como antes', () {
    expect(lerPixNubank(r'Você recebeu uma transferência de R$ 0,10 de João Silva.'), (recebido: true, valor: .1, nome: 'João Silva'));
    expect(lerPixNubank(r'Você recebeu um Pix de R$ 1.250,00 de João Silva.'), (recebido: true, valor: 1250.0, nome: 'João Silva'));
    expect(lerPixNubank(r'Transferência recebida Recebemos sua transferência de R$ 0,01.'), (recebido: true, valor: .01, nome: 'Pix recebido'));
  });

  test('O que não saiu da conta não vira gasto', () {
    for (final t in const [
      r'Pix agendado: R$ 50,00 para Ana Souza',
      r'Sua transferência de R$ 50,00 para Ana Souza não foi concluída',
      r'Pix devolvido R$ 50,00 para Ana Souza',
      r'Faça um Pix no crédito e ganhe tempo',
      r'Compra de R$ 20,00 aprovada em Loja Teste',
      r'Você recebeu R$ 10,00 de cashback',
    ]) {
      expect(lerPixNubank(t), isNull, reason: t);
    }
  });

  test('O formato guardado não leva valor nem nome', () {
    final f = formatoDoAviso(r'Tudo certo com seu Pix de R$ 1.234,56 para Ana de Souza Lima');
    expect(f, r'Tudo certo com seu Pix de R$ 0.000,00 para NOME');
    expect(formatoDoAviso(r'Maria Lima, seu Pix para loja da ana foi enviado. R$ 7,00'), r'NOME, seu Pix para NOME foi enviado. R$ 0,00');
  });
}
