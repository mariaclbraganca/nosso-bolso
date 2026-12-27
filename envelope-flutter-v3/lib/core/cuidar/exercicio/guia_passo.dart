part of 'guia.dart';

/// O que o passo de agora pede.
extension PassoDoGuia on GuiaTreino {
  int get alvo => passo.tempo ?? andamento.reps(passo);
  bool get porTempo => passo.tempo != null;

  /// Respiração: 4 segundos puxando, 6 soltando.
  bool get puxando => segundos % 10 < 4;
  int get contaAr => puxando ? 4 - segundos % 10 : 10 - segundos % 10;
}
