/// Toque para os outros aparelhos da família: "algo mudou, releia". Nenhum
/// dado vai junto; cada aparelho busca o que pode ver, com o próprio login.
class SinoFamilia {
  /// Quem escuta as gravações deste aparelho (ver sincronia_provider.dart).
  static void Function()? aoGravar;

  /// Os serviços chamam depois de cada gravação que deu certo.
  static void gravou() => aoGravar?.call();

  static void Function()? _aoCapturar;
  static bool _guardada = false;

  /// Quem relê as telas deste aparelho quando uma captura chega ao servidor.
  static set aoCapturar(void Function()? f) {
    _aoCapturar = f;
    if (f != null && _guardada) {
      _guardada = false;
      f();
    }
  }

  /// Uma notificação capturada chegou ao servidor: este aparelho e os outros
  /// da família releem. Antes de as telas existirem, fica guardado para elas.
  static void capturou() {
    final f = _aoCapturar;
    f == null ? _guardada = true : f();
    gravou();
  }
}
