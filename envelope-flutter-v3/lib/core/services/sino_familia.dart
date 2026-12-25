/// Toque para os outros aparelhos da família: "algo mudou, releia". Nenhum
/// dado vai junto; cada aparelho busca o que pode ver, com o próprio login.
class SinoFamilia {
  /// Quem escuta as gravações deste aparelho (ver sincronia_provider.dart).
  static void Function()? aoGravar;

  /// Os serviços chamam depois de cada gravação que deu certo.
  static void gravou() => aoGravar?.call();
}
